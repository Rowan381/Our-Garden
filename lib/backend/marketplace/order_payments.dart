import '/backend/backend.dart';
import '/backend/cloud_functions/cloud_functions.dart';

/// Client side of the server-controlled order payment flow.
///
/// The app never decides how much an order costs and never writes
/// `buyerPaid` itself (the Firestore rules refuse both). It asks the Cloud
/// Functions in `firebase/functions/order_payments.js` instead, which price
/// the checkout from the order document and only mark the order paid after
/// Stripe confirms it.

/// Result of asking the server to check an order's payment with Stripe.
class OrderPaymentStatus {
  const OrderPaymentStatus({required this.paid, required this.newlyPaid});

  /// The order is paid.
  final bool paid;

  /// This call is the one that flipped the order to paid. True exactly once
  /// per order, so "you've been paid" notifications are not sent twice.
  final bool newlyPaid;
}

/// Result of asking the server to start a Stripe Checkout for an order.
class OrderCheckout {
  const OrderCheckout({this.url, this.alreadyPaid = false});

  /// Stripe Checkout page to open, or null if it could not be created.
  final String? url;

  /// The order turned out to be paid already; nothing to open.
  final bool alreadyPaid;

  bool get succeeded => alreadyPaid || (url != null && url!.isNotEmpty);
}

/// Buyer or seller: asks the server whether [orderRef] has been paid. The
/// server marks the order paid if Stripe says so.
Future<OrderPaymentStatus> confirmOrderPayment(
    DocumentReference orderRef) async {
  final response =
      await makeCloudCall('confirmOrderPayment', {'orderId': orderRef.id});
  return OrderPaymentStatus(
    paid: response['paid'] == true,
    newlyPaid: response['newlyPaid'] == true,
  );
}

/// Buyer only: asks the server for a Stripe Checkout page for [orderRef].
/// The amount comes from the order document on the server.
Future<OrderCheckout> createOrderCheckout(
  DocumentReference orderRef, {
  String? returnUrl,
}) async {
  final response = await makeCloudCall('createOrderCheckoutSession', {
    'orderId': orderRef.id,
    if (returnUrl != null) 'returnUrl': returnUrl,
  });
  final url = response['url'];
  return OrderCheckout(
    url: url is String ? url : null,
    alreadyPaid: response['alreadyPaid'] == true,
  );
}
