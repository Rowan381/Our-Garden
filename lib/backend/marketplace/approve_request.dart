import 'dart:math' as math;

import '/backend/backend.dart';

/// Approves a buyer's pending basket on behalf of its seller.
///
/// Everything happens inside one Firestore transaction so that:
///  * inventory can never go negative (quantities are clamped to stock and
///    written as explicit values, not blind increments);
///  * a request can only be approved once (the basket is re-read inside the
///    transaction and deleted by it, so a second tap or a second device sees
///    it gone and aborts);
///  * concurrent approvals that touch the same product are serialised by
///    Firestore, so the second one sees the first one's stock;
///  * the order, the stock changes and the basket deletion all commit
///    together or not at all, so there are no orphan or half-filled orders.
///  * the order document reuses the basket's id, which lets the Firestore
///    rules verify that every order comes from exactly one approved request.
///
/// Partial fulfilment: if 3 units are requested but only 2 exist, 2 are
/// approved and the order records exactly 2. A product that reaches zero
/// stock is kept as a document with `units: 0` and `for_sale: false`.
///
/// Prices are taken from the listing at approval time, which matches how the
/// rest of the basket UI refreshes `pricepu` from the product on every load.
///
/// Throws an [ApproveRequestException] subtype when the request cannot be
/// approved. Nothing is written in that case.
Future<ApproveRequestResult> approvePendingBasket({
  required FirebaseFirestore firestore,
  required DocumentReference pendingBasketRef,
  required DocumentReference approverRef,
}) {
  return firestore.runTransaction<ApproveRequestResult>((tx) async {
    final basketSnap = await tx.get(pendingBasketRef);
    if (!basketSnap.exists) {
      throw const RequestAlreadyHandledException();
    }
    final basket = PendingBasketRecord.fromSnapshot(basketSnap);
    final buyerRef = basket.buyerRef;
    final sellerRef = basket.sellerRef;
    if (buyerRef == null || sellerRef == null) {
      throw const InvalidRequestException(
          'This request is missing buyer or seller information.');
    }
    if (sellerRef.path != approverRef.path) {
      throw const NotRequestSellerException();
    }

    // Merge duplicate lines for the same listing so its stock is checked
    // once, then read every product. Firestore transactions require every
    // read to happen before any write.
    final requested = <String, _RequestedLine>{};
    for (final item in basket.basketItems) {
      final ref = item.productRef;
      if (ref == null || item.quantity <= 0) continue;
      requested.update(
        ref.path,
        (line) => line..quantity += item.quantity,
        ifAbsent: () => _RequestedLine(ref, item.quantity, item.pricepu),
      );
    }
    final lines = requested.values.toList();
    final productSnaps = <DocumentSnapshot>[];
    for (final line in lines) {
      productSnaps.add(await tx.get(line.productRef));
    }

    final lineItems = <ApprovedLineItem>[];
    final orderItems = <OrderItemsStruct>[];
    final productUpdates = <DocumentReference, Map<String, dynamic>>{};
    double total = 0.0;

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final snap = productSnaps[i];
      if (!snap.exists) {
        // Listing was removed since the request was made; nothing to sell.
        lineItems.add(ApprovedLineItem(
          productRef: line.productRef,
          requested: line.quantity,
          approved: 0,
          remainingUnits: 0,
          pricePerUnit: line.pricepu,
        ));
        continue;
      }
      final product = ProductRecord.fromSnapshot(snap);
      if (product.seller?.path != sellerRef.path) {
        throw const InvalidRequestException(
            'This request contains a listing that belongs to another seller.');
      }

      final available = math.max(0, product.units);
      final approved = math.min(line.quantity, available);
      final remaining = available - approved;

      lineItems.add(ApprovedLineItem(
        productRef: product.reference,
        requested: line.quantity,
        approved: approved,
        remainingUnits: remaining,
        pricePerUnit: product.price,
      ));
      if (approved == 0) continue;

      productUpdates[product.reference] = <String, dynamic>{
        'units': remaining,
        'psold': product.psold + approved,
        if (remaining == 0) 'for_sale': false,
      };
      orderItems.add(OrderItemsStruct(
        quantity: approved,
        totalPrice: approved * product.price,
        image: product.image,
        productName: product.title,
      ));
      total += approved * product.price;
    }

    if (orderItems.isEmpty) {
      throw const NothingInStockException();
    }

    productUpdates.forEach(tx.update);

    // The order takes the basket's id. The security rules use that to prove
    // the order came from a real request between these two people that this
    // same transaction consumes, so an order cannot be invented or created
    // twice for one request.
    final orderRef = firestore.collection('orders').doc(pendingBasketRef.id);
    tx.set(orderRef, {
      ...createOrdersRecordData(
        buyer: buyerRef,
        seller: sellerRef,
        totalPrice: total,
        buyerPaid: false,
      ),
      'items': getOrderItemsListFirestoreData(orderItems),
    });
    tx.delete(pendingBasketRef);

    return ApproveRequestResult(
      orderRef: orderRef,
      buyerRef: buyerRef,
      sellerRef: sellerRef,
      lineItems: lineItems,
      totalPrice: total,
    );
  });
}

/// One requested listing and how much of it was actually approved.
class ApprovedLineItem {
  const ApprovedLineItem({
    required this.productRef,
    required this.requested,
    required this.approved,
    required this.remainingUnits,
    required this.pricePerUnit,
  });

  final DocumentReference productRef;
  final int requested;
  final int approved;
  final int remainingUnits;
  final double pricePerUnit;

  bool get partiallyFilled => approved > 0 && approved < requested;
  bool get soldOut => remainingUnits == 0;
}

class ApproveRequestResult {
  const ApproveRequestResult({
    required this.orderRef,
    required this.buyerRef,
    required this.sellerRef,
    required this.lineItems,
    required this.totalPrice,
  });

  final DocumentReference orderRef;
  final DocumentReference buyerRef;
  final DocumentReference sellerRef;
  final List<ApprovedLineItem> lineItems;
  final double totalPrice;

  int get approvedUnits =>
      lineItems.fold(0, (sum, item) => sum + item.approved);
  bool get anyPartiallyFilled => lineItems.any((item) => item.partiallyFilled);
}

/// Base type for every reason an approval can be refused. The message is
/// safe to show to the seller.
abstract class ApproveRequestException implements Exception {
  const ApproveRequestException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// The basket no longer exists: it was already approved (possibly from
/// another device or a double tap) or the buyer withdrew it.
class RequestAlreadyHandledException extends ApproveRequestException {
  const RequestAlreadyHandledException()
      : super('This request has already been approved or withdrawn.');
}

class NotRequestSellerException extends ApproveRequestException {
  const NotRequestSellerException()
      : super('Only the seller can approve this request.');
}

class NothingInStockException extends ApproveRequestException {
  const NothingInStockException()
      : super('None of the requested items are in stock.');
}

class InvalidRequestException extends ApproveRequestException {
  const InvalidRequestException(super.message);
}

class _RequestedLine {
  _RequestedLine(this.productRef, this.quantity, this.pricepu);
  final DocumentReference productRef;
  int quantity;
  final double pricepu;
}
