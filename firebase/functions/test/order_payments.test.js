// Unit tests for order_payments.js. No Firebase, no Stripe, no network:
// Firestore and Stripe are replaced by small in-memory fakes.
//
//   cd firebase/functions && npm test
const { describe, it, beforeEach } = require("node:test");
const assert = require("node:assert/strict");
const {
  makeOrderPaymentHandlers,
  chargeForOrder,
  safeReturnUrl,
} = require("../order_payments");

class HttpsError extends Error {
  constructor(code, message) {
    super(message);
    this.code = code;
  }
}

const ref = (uid) => ({ path: `users/${uid}` });
const as = (uid) => (uid ? { auth: { uid } } : {});

function fakeFirestore(orders) {
  return {
    collection: (name) => {
      assert.equal(name, "orders");
      return {
        doc: (id) => ({
          get: async () => ({
            exists: id in orders,
            data: () => ({ ...orders[id] }),
          }),
          update: async (patch) => {
            assert.ok(id in orders, "update of a missing order");
            Object.assign(orders[id], patch);
          },
        }),
      };
    },
  };
}

function fakeStripe() {
  const sessions = {};
  const created = [];
  return {
    sessions,
    created,
    checkout: {
      sessions: {
        create: async (params) => {
          const id = `cs_${created.length + 1}`;
          const amount = params.line_items.reduce(
            (sum, li) => sum + li.price_data.unit_amount * li.quantity,
            0,
          );
          sessions[id] = {
            id,
            url: `https://checkout.stripe.test/${id}`,
            payment_status: "unpaid",
            currency: params.line_items[0].price_data.currency,
            amount_total: amount,
            metadata: params.metadata,
          };
          created.push(params);
          return sessions[id];
        },
        retrieve: async (id) => {
          if (!(id in sessions)) throw new Error("No such session");
          return sessions[id];
        },
      },
    },
  };
}

let orders;
let stripe;
let handlers;

beforeEach(() => {
  orders = {
    o1: {
      buyer: ref("buyer"),
      seller: ref("seller"),
      totalPrice: 19.99,
      buyerPaid: false,
    },
  };
  stripe = fakeStripe();
  handlers = makeOrderPaymentHandlers({
    firestore: fakeFirestore(orders),
    getStripe: () => stripe,
    HttpsError,
    serverTimestamp: () => "SERVER_TIME",
  });
});

describe("chargeForOrder", () => {
  it("charges the order total plus the 30c + 3.4% card fee", () => {
    assert.deepEqual(chargeForOrder({ totalPrice: 10 }), {
      itemsCents: 1000,
      feeCents: 64,
      totalCents: 1064,
    });
  });
  it("rounds to the nearest cent instead of dropping one", () => {
    // 19.99 * 100 is 1998.9999999999998 in floating point.
    assert.equal(chargeForOrder({ totalPrice: 19.99 }).itemsCents, 1999);
  });
  it("has no charge for a missing, zero or negative total", () => {
    assert.equal(chargeForOrder({}), null);
    assert.equal(chargeForOrder({ totalPrice: 0 }), null);
    assert.equal(chargeForOrder({ totalPrice: -5 }), null);
  });
});

describe("safeReturnUrl", () => {
  it("only sends buyers back to the app's store pages", () => {
    const play =
      "https://play.google.com/store/apps/details?id=com.plantculture";
    assert.equal(safeReturnUrl(play), play);
    assert.match(safeReturnUrl("https://evil.example/phish"), /apps\.apple\.com/);
    assert.match(safeReturnUrl(undefined), /apps\.apple\.com/);
  });
});

describe("createOrderCheckoutSession", () => {
  it("prices the session from the order, ignoring anything the caller sends", async () => {
    const res = await handlers.createOrderCheckoutSession(
      { orderId: "o1", pricePerUnit: 1, amount: 1, totalPrice: 0.01 },
      as("buyer"),
    );
    assert.equal(res.url, "https://checkout.stripe.test/cs_1");
    const params = stripe.created[0];
    assert.deepEqual(
      params.line_items.map((li) => li.price_data.unit_amount),
      [1999, 97],
    );
    assert.deepEqual(params.metadata, { orderId: "o1" });
    assert.equal(orders.o1.stripeSessionID, "cs_1");
    assert.equal(orders.o1.buyerPaid, false);
  });

  it("refuses signed-out callers, the seller and strangers", async () => {
    await assert.rejects(
      handlers.createOrderCheckoutSession({ orderId: "o1" }, as(null)),
      { code: "unauthenticated" },
    );
    for (const uid of ["seller", "stranger"]) {
      await assert.rejects(
        handlers.createOrderCheckoutSession({ orderId: "o1" }, as(uid)),
        { code: "permission-denied" },
      );
    }
    assert.equal(stripe.created.length, 0);
  });

  it("gives the same answer for a missing order as for someone else's", async () => {
    await assert.rejects(
      handlers.createOrderCheckoutSession({ orderId: "nope" }, as("buyer")),
      { code: "permission-denied" },
    );
    await assert.rejects(
      handlers.createOrderCheckoutSession({ orderId: "../users/x" }, as("buyer")),
      { code: "invalid-argument" },
    );
  });

  it("does not charge twice for an order that is already paid", async () => {
    orders.o1.buyerPaid = true;
    const res = await handlers.createOrderCheckoutSession(
      { orderId: "o1" },
      as("buyer"),
    );
    assert.deepEqual(res, { alreadyPaid: true });
    assert.equal(stripe.created.length, 0);
  });

  it("notices an earlier checkout that was paid and settles the order instead of charging again", async () => {
    await handlers.createOrderCheckoutSession({ orderId: "o1" }, as("buyer"));
    stripe.sessions.cs_1.payment_status = "paid";
    const res = await handlers.createOrderCheckoutSession(
      { orderId: "o1" },
      as("buyer"),
    );
    assert.deepEqual(res, { alreadyPaid: true });
    assert.equal(stripe.created.length, 1);
    assert.equal(orders.o1.buyerPaid, true);
  });

  it("refuses an order with nothing to pay", async () => {
    orders.o1.totalPrice = 0;
    await assert.rejects(
      handlers.createOrderCheckoutSession({ orderId: "o1" }, as("buyer")),
      { code: "failed-precondition" },
    );
  });
});

describe("confirmOrderPayment", () => {
  it("stays unpaid until Stripe says the session is paid", async () => {
    assert.deepEqual(
      await handlers.confirmOrderPayment({ orderId: "o1" }, as("buyer")),
      { paid: false, newlyPaid: false },
    );
    await handlers.createOrderCheckoutSession({ orderId: "o1" }, as("buyer"));
    assert.deepEqual(
      await handlers.confirmOrderPayment({ orderId: "o1" }, as("buyer")),
      { paid: false, newlyPaid: false },
    );
    assert.equal(orders.o1.buyerPaid, false);
  });

  it("marks the order paid once, for the buyer or the seller", async () => {
    await handlers.createOrderCheckoutSession({ orderId: "o1" }, as("buyer"));
    stripe.sessions.cs_1.payment_status = "paid";
    assert.deepEqual(
      await handlers.confirmOrderPayment({ orderId: "o1" }, as("seller")),
      { paid: true, newlyPaid: true },
    );
    assert.equal(orders.o1.buyerPaid, true);
    assert.equal(orders.o1.paidAt, "SERVER_TIME");
    assert.deepEqual(
      await handlers.confirmOrderPayment({ orderId: "o1" }, as("buyer")),
      { paid: true, newlyPaid: false },
    );
  });

  it("rejects a paid session that belongs to a different order", async () => {
    orders.o2 = {
      buyer: ref("buyer"),
      seller: ref("seller"),
      totalPrice: 1,
      buyerPaid: false,
    };
    await handlers.createOrderCheckoutSession({ orderId: "o2" }, as("buyer"));
    stripe.sessions.cs_1.payment_status = "paid";
    // Pretend the cheap, paid session id was attached to the expensive order.
    orders.o1.stripeSessionID = "cs_1";
    assert.deepEqual(
      await handlers.confirmOrderPayment({ orderId: "o1" }, as("buyer")),
      { paid: false, newlyPaid: false },
    );
    assert.equal(orders.o1.buyerPaid, false);
  });

  it("rejects a paid session for less than the order costs", async () => {
    await handlers.createOrderCheckoutSession({ orderId: "o1" }, as("buyer"));
    stripe.sessions.cs_1.payment_status = "paid";
    stripe.sessions.cs_1.amount_total = 50;
    assert.deepEqual(
      await handlers.confirmOrderPayment({ orderId: "o1" }, as("buyer")),
      { paid: false, newlyPaid: false },
    );
  });

  it("refuses strangers and signed-out callers", async () => {
    await assert.rejects(
      handlers.confirmOrderPayment({ orderId: "o1" }, as("stranger")),
      { code: "permission-denied" },
    );
    await assert.rejects(
      handlers.confirmOrderPayment({ orderId: "o1" }, as(null)),
      { code: "unauthenticated" },
    );
  });
});
