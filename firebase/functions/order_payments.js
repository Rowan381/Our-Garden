// Server-side payment for marketplace orders.
//
// Why this exists: the app used to (1) let the buyer's phone choose the
// amount for the Stripe Checkout session and (2) let the buyer's phone write
// `buyerPaid: true` on the order. Either one lets a buyer get produce
// without paying. Now:
//   * createOrderCheckoutSession reads the amount from the order document
//     (which the Firestore rules freeze at approval time), never from the
//     caller;
//   * confirmOrderPayment asks Stripe whether THIS order's session was paid
//     in full, and only then sets `buyerPaid`.
// Clients can no longer write `buyerPaid` or `stripeSessionID` at all
// (see firebase/firestore.rules).
//
// The handlers take their dependencies as arguments so they can be unit
// tested without Firebase or Stripe (see test/order_payments.test.js).

const kCurrency = "usd";
const kProductName = "Homegrown Produce";
const kDefaultReturnUrl =
  "https://apps.apple.com/us/app/ourgarden-grow-sell-locally/id6504259412";
// After checkout Stripe sends the buyer back to the app's store page. Only
// these destinations are accepted from the caller.
const kAllowedReturnUrlPrefixes = [
  "https://apps.apple.com/",
  "https://play.google.com/store/apps/details?id=com.plantculture",
];
// Stripe will not charge less than this (in cents) for USD.
const kMinimumChargeCents = 50;

/**
 * What the buyer is charged for an order, in cents. Mirrors the pricing the
 * app has always used: the order total plus a pass-through card fee of
 * 30 cents + 3.4%.
 */
function chargeForOrder(order) {
  const totalPrice = Number(order.totalPrice);
  if (!Number.isFinite(totalPrice) || totalPrice <= 0) {
    return null;
  }
  const itemsCents = Math.round(totalPrice * 100);
  const feeCents = Math.floor(30 + 0.034 * itemsCents);
  return { itemsCents, feeCents, totalCents: itemsCents + feeCents };
}

function safeReturnUrl(url) {
  if (
    typeof url === "string" &&
    kAllowedReturnUrlPrefixes.some((prefix) => url.startsWith(prefix))
  ) {
    return url;
  }
  return kDefaultReturnUrl;
}

/** True when `session` is a fully paid Stripe session for this exact order. */
function sessionPaysForOrder(session, orderId, order) {
  const charge = chargeForOrder(order);
  return (
    !!session &&
    !!charge &&
    session.payment_status === "paid" &&
    !!session.metadata &&
    session.metadata.orderId === orderId &&
    session.currency === kCurrency &&
    Number(session.amount_total) >= charge.totalCents
  );
}

/**
 * @param {object} deps
 * @param {FirebaseFirestore.Firestore} deps.firestore Admin Firestore.
 * @param {() => object} deps.getStripe Returns a Stripe client.
 * @param {Function} deps.HttpsError functions.https.HttpsError.
 * @param {() => any} deps.serverTimestamp FieldValue.serverTimestamp.
 */
function makeOrderPaymentHandlers({
  firestore,
  getStripe,
  HttpsError,
  serverTimestamp,
}) {
  async function loadOrderForCaller(data, context, { allowSeller }) {
    if (!context || !context.auth) {
      throw new HttpsError("unauthenticated", "Please sign in first.");
    }
    const orderId = data && data.orderId;
    if (typeof orderId !== "string" || !/^[A-Za-z0-9_-]{1,128}$/.test(orderId)) {
      throw new HttpsError("invalid-argument", "A valid orderId is required.");
    }
    const orderRef = firestore.collection("orders").doc(orderId);
    const snap = await orderRef.get();
    const callerPath = `users/${context.auth.uid}`;
    const order = snap.exists ? snap.data() : null;
    const isBuyer = !!order && !!order.buyer && order.buyer.path === callerPath;
    const isSeller =
      !!order && !!order.seller && order.seller.path === callerPath;
    // Same answer for "missing" and "not yours" so order ids cannot be probed.
    if (!order || !(isBuyer || (allowSeller && isSeller))) {
      throw new HttpsError("permission-denied", "This is not your order.");
    }
    return { orderId, orderRef, order };
  }

  async function markPaid(orderRef) {
    await orderRef.update({ buyerPaid: true, paidAt: serverTimestamp() });
  }

  /**
   * Buyer only. Returns `{ url }` for a Stripe Checkout page priced from the
   * order document, or `{ alreadyPaid: true }` if there is nothing to pay.
   */
  async function createOrderCheckoutSession(data, context) {
    const { orderId, orderRef, order } = await loadOrderForCaller(
      data,
      context,
      { allowSeller: false },
    );
    if (order.buyerPaid === true) {
      return { alreadyPaid: true };
    }
    const charge = chargeForOrder(order);
    if (!charge || charge.totalCents < kMinimumChargeCents) {
      throw new HttpsError(
        "failed-precondition",
        "This order has no payable total.",
      );
    }
    const stripe = getStripe();

    // If an earlier checkout for this order was already paid, do not charge
    // the buyer a second time.
    if (order.stripeSessionID) {
      let previous = null;
      try {
        previous = await stripe.checkout.sessions.retrieve(
          order.stripeSessionID,
        );
      } catch (e) {
        previous = null;
      }
      if (sessionPaysForOrder(previous, orderId, order)) {
        await markPaid(orderRef);
        return { alreadyPaid: true };
      }
    }

    const returnUrl = safeReturnUrl(data.returnUrl);
    const session = await stripe.checkout.sessions.create({
      mode: "payment",
      success_url: returnUrl,
      cancel_url: returnUrl,
      client_reference_id: orderId,
      metadata: { orderId },
      line_items: [
        {
          quantity: 1,
          price_data: {
            currency: kCurrency,
            product_data: { name: kProductName },
            unit_amount: charge.itemsCents,
          },
        },
        {
          quantity: 1,
          price_data: {
            currency: kCurrency,
            product_data: { name: "Stripe Fee" },
            unit_amount: charge.feeCents,
          },
        },
      ],
    });
    await orderRef.update({ stripeSessionID: session.id });
    return { url: session.url, sessionId: session.id };
  }

  /**
   * Buyer or seller. Checks with Stripe and marks the order paid if (and only
   * if) its checkout session was paid in full. Returns `{ paid }`, plus
   * `newlyPaid: true` the one time the order flips to paid.
   */
  async function confirmOrderPayment(data, context) {
    const { orderId, orderRef, order } = await loadOrderForCaller(
      data,
      context,
      { allowSeller: true },
    );
    if (order.buyerPaid === true) {
      return { paid: true, newlyPaid: false };
    }
    if (!order.stripeSessionID) {
      return { paid: false, newlyPaid: false };
    }
    const session = await getStripe().checkout.sessions.retrieve(
      order.stripeSessionID,
    );
    if (!sessionPaysForOrder(session, orderId, order)) {
      return { paid: false, newlyPaid: false };
    }
    await markPaid(orderRef);
    return { paid: true, newlyPaid: true };
  }

  return { createOrderCheckoutSession, confirmOrderPayment };
}

module.exports = {
  makeOrderPaymentHandlers,
  chargeForOrder,
  safeReturnUrl,
  sessionPaysForOrder,
};
