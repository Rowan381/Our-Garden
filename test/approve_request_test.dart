// Unit tests for the transaction-based request approval.
//
// Runs against fake_cloud_firestore, so no emulator or network is needed:
//   flutter test test/approve_request_test.dart
//
// True concurrency (two sellers' devices racing on the same product) cannot
// be simulated by the in-memory fake; that guarantee comes from Firestore's
// transaction semantics and is exercised against the real emulator in
// firebase/test/firestore.rules.test.mjs.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:editing/backend/marketplace/approve_request.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore db;
  late DocumentReference seller;
  late DocumentReference buyer;
  late DocumentReference otherUser;

  setUp(() {
    db = FakeFirebaseFirestore();
    seller = db.doc('users/seller_1');
    buyer = db.doc('users/buyer_1');
    otherUser = db.doc('users/other_1');
  });

  Future<DocumentReference> addProduct({
    int units = 5,
    double price = 2.0,
    int psold = 0,
    DocumentReference? owner,
    String title = 'Tomatoes',
  }) async {
    final ref = db.collection('product').doc();
    await ref.set({
      'title': title,
      'image': 'https://example.com/$title.jpg',
      'seller': owner ?? seller,
      'units': units,
      'price': price,
      'psold': psold,
      'for_sale': true,
      'isArchived': false,
    });
    return ref;
  }

  Future<DocumentReference> addBasket(
    List<(DocumentReference, int)> items, {
    DocumentReference? buyerRef,
    DocumentReference? sellerRef,
  }) async {
    final ref = db.collection('pendingBasket').doc();
    await ref.set({
      'buyerRef': buyerRef ?? buyer,
      'sellerRef': sellerRef ?? seller,
      'basketItems': [
        for (final (product, qty) in items)
          {'productRef': product, 'quantity': qty, 'pricepu': 2.0},
      ],
    });
    return ref;
  }

  Future<ApproveRequestResult> approve(DocumentReference basket,
          {DocumentReference? by}) =>
      approvePendingBasket(
        firestore: db,
        pendingBasketRef: basket,
        approverRef: by ?? seller,
      );

  Future<Map<String, dynamic>> data(DocumentReference ref) async =>
      (await ref.get()).data()! as Map<String, dynamic>;

  Future<List<Map<String, dynamic>>> allOrders() async =>
      (await db.collection('orders').get())
          .docs
          .map((d) => d.data())
          .toList();

  group('happy path', () {
    test('decrements stock, records sold count and creates one order',
        () async {
      final product = await addProduct(units: 5, price: 2.0);
      final basket = await addBasket([(product, 2)]);

      final result = await approve(basket);

      final p = await data(product);
      expect(p['units'], 3);
      expect(p['psold'], 2);
      expect(p['for_sale'], isTrue);

      final orders = await allOrders();
      expect(orders, hasLength(1));
      final order = orders.single;
      // The order reuses the basket's id; the Firestore rules rely on this
      // to prove the order came from this request.
      expect(result.orderRef.id, basket.id);
      expect((order['buyer'] as DocumentReference).path, buyer.path);
      expect((order['seller'] as DocumentReference).path, seller.path);
      expect(order['buyerPaid'], isFalse);
      expect(order['totalPrice'], 4.0);
      final items = order['items'] as List;
      expect(items, hasLength(1));
      expect(items.single['quantity'], 2);
      expect(items.single['totalPrice'], 4.0);
      expect(items.single['productName'], 'Tomatoes');

      expect((await basket.get()).exists, isFalse,
          reason: 'basket is consumed by the approval');
      expect(result.approvedUnits, 2);
      expect(result.totalPrice, 4.0);
      expect(result.anyPartiallyFilled, isFalse);
    });

    test('uses the current listing price for the order', () async {
      final product = await addProduct(units: 10, price: 3.5);
      final basket = await addBasket([(product, 2)]); // pricepu 2.0 in basket

      final result = await approve(basket);

      expect(result.totalPrice, 7.0);
      expect((await allOrders()).single['totalPrice'], 7.0);
    });
  });

  group('insufficient stock', () {
    test('request 3 with only 2 in stock approves exactly 2', () async {
      final product = await addProduct(units: 2, price: 2.0);
      final basket = await addBasket([(product, 3)]);

      final result = await approve(basket);

      final p = await data(product);
      expect(p['units'], 0, reason: 'never negative');
      expect(p['psold'], 2);
      expect(p['for_sale'], isFalse, reason: 'sold out listing is paused');
      expect((await product.get()).exists, isTrue,
          reason: 'sold out product is kept as a document');

      final order = (await allOrders()).single;
      expect((order['items'] as List).single['quantity'], 2);
      expect(order['totalPrice'], 4.0);
      expect(result.lineItems.single.requested, 3);
      expect(result.lineItems.single.approved, 2);
      expect(result.anyPartiallyFilled, isTrue);
    });

    test('exact sell-out keeps the product with units 0 and for_sale false',
        () async {
      final product = await addProduct(units: 4, psold: 6);
      final basket = await addBasket([(product, 4)]);

      await approve(basket);

      final p = await data(product);
      expect(p['units'], 0);
      expect(p['psold'], 10);
      expect(p['for_sale'], isFalse);
    });

    test('out-of-stock line is dropped, in-stock line is still approved',
        () async {
      final soldOut = await addProduct(units: 0, title: 'Basil');
      final inStock = await addProduct(units: 5, title: 'Mint', price: 1.0);
      final basket = await addBasket([(soldOut, 2), (inStock, 3)]);

      final result = await approve(basket);

      final order = (await allOrders()).single;
      final items = order['items'] as List;
      expect(items, hasLength(1));
      expect(items.single['productName'], 'Mint');
      expect(items.single['quantity'], 3);
      expect(order['totalPrice'], 3.0);
      expect((await data(soldOut))['units'], 0);
      expect((await data(inStock))['units'], 2);
      expect(result.lineItems.where((l) => l.approved == 0), hasLength(1));
    });

    test('nothing in stock: throws, writes nothing, basket survives', () async {
      final product = await addProduct(units: 0);
      final basket = await addBasket([(product, 2)]);

      await expectLater(
          approve(basket), throwsA(isA<NothingInStockException>()));

      expect(await allOrders(), isEmpty);
      expect((await basket.get()).exists, isTrue);
      expect((await data(product))['units'], 0);
    });

    test('duplicate lines for one product are merged before clamping',
        () async {
      final product = await addProduct(units: 5);
      final basket = await addBasket([(product, 3), (product, 4)]);

      await approve(basket);

      final p = await data(product);
      expect(p['units'], 0);
      expect(p['psold'], 5);
      final order = (await allOrders()).single;
      expect((order['items'] as List).single['quantity'], 5);
    });
  });

  group('duplicate approvals', () {
    test('second approval of the same basket is rejected and changes nothing',
        () async {
      final product = await addProduct(units: 5);
      final basket = await addBasket([(product, 2)]);

      await approve(basket);
      await expectLater(
          approve(basket), throwsA(isA<RequestAlreadyHandledException>()));

      expect((await data(product))['units'], 3, reason: 'decremented once');
      expect((await data(product))['psold'], 2);
      expect(await allOrders(), hasLength(1));
    });
  });

  group('two requests for the same stock', () {
    test('the second approval only gets what is left and stock stops at 0',
        () async {
      final product = await addProduct(units: 5);
      final basketA = await addBasket([(product, 3)]);
      final basketB = await addBasket([(product, 3)], buyerRef: otherUser);

      final a = await approve(basketA);
      final b = await approve(basketB);

      expect(a.approvedUnits, 3);
      expect(b.approvedUnits, 2);
      final p = await data(product);
      expect(p['units'], 0);
      expect(p['psold'], 5);
      expect(p['for_sale'], isFalse);
      final quantities = (await allOrders())
          .map((o) => (o['items'] as List).single['quantity'] as int)
          .toList()
        ..sort();
      expect(quantities, [2, 3]);
    });
  });

  group('authorization inside the transaction', () {
    test('someone other than the seller cannot approve', () async {
      final product = await addProduct(units: 5);
      final basket = await addBasket([(product, 2)]);

      await expectLater(approve(basket, by: buyer),
          throwsA(isA<NotRequestSellerException>()));
      await expectLater(approve(basket, by: otherUser),
          throwsA(isA<NotRequestSellerException>()));

      expect((await data(product))['units'], 5);
      expect(await allOrders(), isEmpty);
      expect((await basket.get()).exists, isTrue);
    });

    test('a basket pointing at another seller\'s listing is refused whole',
        () async {
      final mine = await addProduct(units: 5, title: 'Mine');
      final theirs =
          await addProduct(units: 5, title: 'Theirs', owner: otherUser);
      final basket = await addBasket([(mine, 1), (theirs, 1)]);

      await expectLater(
          approve(basket), throwsA(isA<InvalidRequestException>()));

      expect((await data(mine))['units'], 5, reason: 'no partial write');
      expect((await data(theirs))['units'], 5);
      expect(await allOrders(), isEmpty);
    });

    test('basket missing buyer or seller is refused', () async {
      final product = await addProduct();
      final basket = db.collection('pendingBasket').doc();
      await basket.set({
        'sellerRef': seller,
        'basketItems': [
          {'productRef': product, 'quantity': 1, 'pricepu': 2.0}
        ],
      });

      await expectLater(
          approve(basket), throwsA(isA<InvalidRequestException>()));
      expect(await allOrders(), isEmpty);
    });
  });
}
