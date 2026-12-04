// Firestore security rules tests for the marketplace collections
// (product, pendingBasket, orders) in ../firestore.rules.
//
// Runs ONLY against the local emulator (project id "demo-our-garden" is a
// demo project that can never touch production):
//   npm test
//
// The last two groups also exercise the approval transaction shape used by
// lib/backend/marketplace/approve_request.dart, including two genuinely
// concurrent approvals of the same product.
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  increment,
  orderBy,
  query,
  runTransaction,
  setDoc,
  arrayUnion,
  updateDoc,
  where,
  writeBatch,
} from 'firebase/firestore';

const PROJECT_ID = 'demo-our-garden';
const SELLER = 'seller_uid';
const BUYER = 'buyer_uid';
const OTHER = 'other_uid';

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'),
    },
  });
});
after(async () => env.cleanup());
beforeEach(async () => env.clearFirestore());

const as = (uid) =>
  uid ? env.authenticatedContext(uid).firestore() : env.unauthenticatedContext().firestore();
const userRef = (db, uid) => doc(db, 'users', uid);
const seed = (fn) => env.withSecurityRulesDisabled((ctx) => fn(ctx.firestore()));

const productData = (db, { seller = SELLER, units = 5, price = 2 } = {}) => ({
  title: 'Tomatoes',
  seller: userRef(db, seller),
  units,
  price,
  psold: 0,
  for_sale: true,
  isArchived: false,
});
const basketData = (db, { buyer = BUYER, seller = SELLER, productId = 'p1', qty = 3 } = {}) => ({
  buyerRef: userRef(db, buyer),
  sellerRef: userRef(db, seller),
  basketItems: [{ productRef: doc(db, 'product', productId), quantity: qty, pricepu: 2 }],
});
const orderData = (db, { buyer = BUYER, seller = SELLER } = {}) => ({
  buyer: userRef(db, buyer),
  seller: userRef(db, seller),
  totalPrice: 6,
  buyerPaid: false,
  items: [{ quantity: 3, totalPrice: 6, productName: 'Tomatoes' }],
});

describe('product (listings)', () => {
  beforeEach(() => seed((db) => setDoc(doc(db, 'product', 'p1'), productData(db))));

  it('anyone can read a listing', async () => {
    await assertSucceeds(getDoc(doc(as(null), 'product', 'p1')));
    await assertSucceeds(getDoc(doc(as(BUYER), 'product', 'p1')));
  });

  it('a seller can create a listing they own', async () => {
    const db = as(SELLER);
    await assertSucceeds(setDoc(doc(db, 'product', 'new'), productData(db)));
  });

  it('nobody can create a listing attributed to someone else', async () => {
    const other = as(OTHER);
    await assertFails(setDoc(doc(other, 'product', 'spoof'), productData(other, { seller: SELLER })));
    const anon = as(null);
    await assertFails(setDoc(doc(anon, 'product', 'anon'), productData(anon)));
  });

  it('a listing cannot be created with negative stock or a negative price', async () => {
    const db = as(SELLER);
    await assertFails(setDoc(doc(db, 'product', 'neg'), productData(db, { units: -1 })));
    await assertFails(setDoc(doc(db, 'product', 'neg'), productData(db, { price: -1 })));
    await assertFails(updateDoc(doc(db, 'product', 'p1'), { price: -0.5 }));
  });

  it('only the owning seller can update a listing', async () => {
    await assertSucceeds(updateDoc(doc(as(SELLER), 'product', 'p1'), { units: 4 }));
    await assertFails(updateDoc(doc(as(BUYER), 'product', 'p1'), { units: 4 }));
    await assertFails(updateDoc(doc(as(OTHER), 'product', 'p1'), { price: 0 }));
    await assertFails(updateDoc(doc(as(null), 'product', 'p1'), { units: 4 }));
  });

  it('the owner cannot hand the listing to another seller', async () => {
    const db = as(SELLER);
    await assertFails(updateDoc(doc(db, 'product', 'p1'), { seller: userRef(db, OTHER) }));
  });

  it('stock can never be written below zero, even by the owner', async () => {
    const db = as(SELLER);
    await assertFails(updateDoc(doc(db, 'product', 'p1'), { units: -1 }));
    await assertSucceeds(updateDoc(doc(db, 'product', 'p1'), { units: 0, for_sale: false }));
  });

  it('a blind increment that would go negative is rejected', async () => {
    const db = as(SELLER);
    await assertSucceeds(updateDoc(doc(db, 'product', 'p1'), { units: increment(-3) })); // 5 -> 2
    await assertFails(updateDoc(doc(db, 'product', 'p1'), { units: increment(-3) })); // 2 -> -1
    const snap = await getDoc(doc(db, 'product', 'p1'));
    assert.equal(snap.data().units, 2);
  });

  it('only the owning seller can delete a listing', async () => {
    await assertFails(deleteDoc(doc(as(OTHER), 'product', 'p1')));
    await assertFails(deleteDoc(doc(as(BUYER), 'product', 'p1')));
    await assertSucceeds(deleteDoc(doc(as(SELLER), 'product', 'p1')));
  });
});

describe('pendingBasket (buyer requests)', () => {
  beforeEach(() =>
    seed(async (db) => {
      await setDoc(doc(db, 'product', 'p1'), productData(db));
      await setDoc(doc(db, 'pendingBasket', 'b1'), basketData(db));
    }),
  );

  it('a buyer can create a request for themselves only', async () => {
    const db = as(BUYER);
    await assertSucceeds(setDoc(doc(db, 'pendingBasket', 'mine'), basketData(db)));
    await assertFails(setDoc(doc(db, 'pendingBasket', 'spoof'), basketData(db, { buyer: OTHER })));
    const anon = as(null);
    await assertFails(setDoc(doc(anon, 'pendingBasket', 'anon'), basketData(anon)));
  });

  it('a seller cannot send a purchase request to themselves', async () => {
    const db = as(SELLER);
    await assertFails(setDoc(doc(db, 'pendingBasket', 'self'), basketData(db, { buyer: SELLER, seller: SELLER })));
  });

  it('only the buyer and the seller can read a request', async () => {
    await assertSucceeds(getDoc(doc(as(BUYER), 'pendingBasket', 'b1')));
    await assertSucceeds(getDoc(doc(as(SELLER), 'pendingBasket', 'b1')));
    await assertFails(getDoc(doc(as(OTHER), 'pendingBasket', 'b1')));
    await assertFails(getDoc(doc(as(null), 'pendingBasket', 'b1')));
  });

  it('the existing list queries (filtered by buyerRef / sellerRef) still work', async () => {
    const buyerDb = as(BUYER);
    await assertSucceeds(
      getDocs(query(collection(buyerDb, 'pendingBasket'), where('buyerRef', '==', userRef(buyerDb, BUYER)))),
    );
    const sellerDb = as(SELLER);
    await assertSucceeds(
      getDocs(query(collection(sellerDb, 'pendingBasket'), where('sellerRef', '==', userRef(sellerDb, SELLER)))),
    );
    // An unfiltered dump of everyone's requests is refused.
    await assertFails(getDocs(collection(as(OTHER), 'pendingBasket')));
  });

  it('buyer and seller can edit quantities; strangers cannot', async () => {
    const edit = (db) => ({ basketItems: [{ productRef: doc(db, 'product', 'p1'), quantity: 1, pricepu: 2 }] });
    await assertSucceeds(updateDoc(doc(as(BUYER), 'pendingBasket', 'b1'), edit(as(BUYER))));
    await assertSucceeds(updateDoc(doc(as(SELLER), 'pendingBasket', 'b1'), edit(as(SELLER))));
    await assertFails(updateDoc(doc(as(OTHER), 'pendingBasket', 'b1'), edit(as(OTHER))));
  });

  it('a request cannot be reassigned to a different buyer or seller', async () => {
    const buyerDb = as(BUYER);
    await assertFails(updateDoc(doc(buyerDb, 'pendingBasket', 'b1'), { sellerRef: userRef(buyerDb, OTHER) }));
    await assertFails(updateDoc(doc(buyerDb, 'pendingBasket', 'b1'), { buyerRef: userRef(buyerDb, OTHER) }));
  });

  it('buyer (cancel) and seller (approve) can delete; strangers cannot', async () => {
    await assertFails(deleteDoc(doc(as(OTHER), 'pendingBasket', 'b1')));
    await assertSucceeds(deleteDoc(doc(as(SELLER), 'pendingBasket', 'b1')));
    await seed((db) => setDoc(doc(db, 'pendingBasket', 'b2'), basketData(db)));
    await assertSucceeds(deleteDoc(doc(as(BUYER), 'pendingBasket', 'b2')));
  });
});

describe('orders', () => {
  beforeEach(() =>
    seed(async (db) => {
      await setDoc(doc(db, 'orders', 'o1'), orderData(db));
      await setDoc(doc(db, 'pendingBasket', 'b1'), basketData(db));
    }),
  );

  // An order is created together with the deletion of the basket it was
  // approved from, and takes that basket's id.
  const approveBatch = (db, basketId, order, { deleteBasket = true } = {}) => {
    const batch = writeBatch(db);
    batch.set(doc(db, 'orders', basketId), order);
    if (deleteBasket) batch.delete(doc(db, 'pendingBasket', basketId));
    return batch.commit();
  };

  it('the seller can turn their own pending request into an order', async () => {
    const db = as(SELLER);
    await assertSucceeds(approveBatch(db, 'b1', orderData(db)));
  });

  it('an order cannot be invented without a matching request', async () => {
    const db = as(SELLER);
    // No basket with this id at all.
    await assertFails(setDoc(doc(db, 'orders', 'made-up'), orderData(db)));
    await assertFails(approveBatch(db, 'made-up', orderData(db)));
    // A real basket, but the order names a different buyer.
    await assertFails(approveBatch(db, 'b1', orderData(db, { buyer: OTHER })));
  });

  it('the request must be consumed by the same write, so it cannot become two orders', async () => {
    const db = as(SELLER);
    await assertFails(approveBatch(db, 'b1', orderData(db), { deleteBasket: false }));
    await assertSucceeds(approveBatch(db, 'b1', orderData(db)));
    await assertFails(approveBatch(db, 'b1', orderData(db)));
  });

  it('nobody but the request\'s seller can create the order', async () => {
    const buyerDb = as(BUYER);
    await assertFails(approveBatch(buyerDb, 'b1', orderData(buyerDb)));
    const otherDb = as(OTHER);
    await assertFails(approveBatch(otherDb, 'b1', orderData(otherDb)));
    await assertFails(approveBatch(otherDb, 'b1', orderData(otherDb, { seller: OTHER })));
    const anon = as(null);
    await assertFails(approveBatch(anon, 'b1', orderData(anon)));
  });

  it('an order cannot be born already paid, with a negative total or with no items', async () => {
    const db = as(SELLER);
    await assertFails(approveBatch(db, 'b1', { ...orderData(db), buyerPaid: true }));
    await assertFails(approveBatch(db, 'b1', { ...orderData(db), stripeSessionID: 'cs_fake' }));
    await assertFails(approveBatch(db, 'b1', { ...orderData(db), totalPrice: -1 }));
    await assertFails(approveBatch(db, 'b1', { ...orderData(db), items: [] }));
  });

  it('only the two parties can read an order', async () => {
    await assertSucceeds(getDoc(doc(as(BUYER), 'orders', 'o1')));
    await assertSucceeds(getDoc(doc(as(SELLER), 'orders', 'o1')));
    await assertFails(getDoc(doc(as(OTHER), 'orders', 'o1')));
    await assertFails(getDoc(doc(as(null), 'orders', 'o1')));
  });

  it('the buyer cannot mark their own order paid or change what it costs', async () => {
    const db = as(BUYER);
    await assertFails(updateDoc(doc(db, 'orders', 'o1'), { buyerPaid: true }));
    await assertFails(updateDoc(doc(db, 'orders', 'o1'), { stripeSessionID: 'cs_someone_elses' }));
    await assertFails(updateDoc(doc(db, 'orders', 'o1'), { totalPrice: 0 }));
  });

  it('the seller can attach the drop-off photo and nothing else', async () => {
    const db = as(SELLER);
    await assertSucceeds(updateDoc(doc(db, 'orders', 'o1'), { fulfillImage: 'x.jpg' }));
    await assertFails(updateDoc(doc(db, 'orders', 'o1'), { buyerPaid: true }));
    await assertFails(updateDoc(doc(db, 'orders', 'o1'), { totalPrice: 600 }));
    await assertFails(updateDoc(doc(db, 'orders', 'o1'), { buyer: userRef(db, OTHER) }));
    await assertFails(updateDoc(doc(db, 'orders', 'o1'), { seller: userRef(db, OTHER) }));
  });

  it('the buyer\'s "my unpaid orders" query still works', async () => {
    const db = as(BUYER);
    await assertSucceeds(
      getDocs(
        query(collection(db, 'orders'), where('buyer', '==', userRef(db, BUYER)), where('buyerPaid', '==', false)),
      ),
    );
    await assertFails(getDocs(collection(as(OTHER), 'orders')));
  });

  it('strangers cannot touch an order and nobody can delete one', async () => {
    await assertFails(updateDoc(doc(as(OTHER), 'orders', 'o1'), { fulfillImage: 'x.jpg' }));
    await assertFails(deleteDoc(doc(as(SELLER), 'orders', 'o1')));
    await assertFails(deleteDoc(doc(as(BUYER), 'orders', 'o1')));
  });
});

// Mirrors approvePendingBasket() in lib/backend/marketplace/approve_request.dart:
// read basket + products, clamp to stock, write explicit units, create the
// order, delete the basket, all in one transaction.
async function approveAsClient(db, basketId) {
  return runTransaction(db, async (tx) => {
    const basketRef = doc(db, 'pendingBasket', basketId);
    const basketSnap = await tx.get(basketRef);
    if (!basketSnap.exists()) throw new Error('already handled');
    const basket = basketSnap.data();
    const reads = [];
    for (const item of basket.basketItems) reads.push([item, await tx.get(item.productRef)]);
    const items = [];
    let total = 0;
    for (const [item, snap] of reads) {
      const p = snap.data();
      const available = Math.max(0, p.units);
      const approved = Math.min(item.quantity, available);
      if (approved === 0) continue;
      const remaining = available - approved;
      const update = { units: remaining, psold: (p.psold ?? 0) + approved };
      if (remaining === 0) update.for_sale = false;
      tx.update(snap.ref, update);
      items.push({ quantity: approved, totalPrice: approved * p.price, productName: p.title });
      total += approved * p.price;
    }
    if (items.length === 0) throw new Error('nothing in stock');
    const orderRef = doc(db, 'orders', basketId); // order id = basket id, checked by the rules
    tx.set(orderRef, { buyer: basket.buyerRef, seller: basket.sellerRef, totalPrice: total, buyerPaid: false, items });
    tx.delete(basketRef);
    return { orderRef, items };
  });
}

describe('approval transaction against the rules', () => {
  beforeEach(() =>
    seed(async (db) => {
      await setDoc(doc(db, 'product', 'p1'), productData(db, { units: 5 }));
      await setDoc(doc(db, 'pendingBasket', 'b1'), basketData(db, { qty: 3 }));
    }),
  );

  it('the seller can run the whole approval transaction', async () => {
    const db = as(SELLER);
    const { items } = await assertSucceeds(approveAsClient(db, 'b1'));
    assert.deepEqual(items.map((i) => i.quantity), [3]);
    assert.equal((await getDoc(doc(db, 'product', 'p1'))).data().units, 2);
    assert.equal((await getDoc(doc(db, 'pendingBasket', 'b1'))).exists(), false);
    const orders = await getDocs(query(collection(db, 'orders'), where('seller', '==', userRef(db, SELLER))));
    assert.equal(orders.size, 1);
  });

  it('the buyer cannot approve their own request', async () => {
    await assertFails(approveAsClient(as(BUYER), 'b1'));
    await seed(async (db) => {
      assert.equal((await getDoc(doc(db, 'product', 'p1'))).data().units, 5);
      assert.equal((await getDoc(doc(db, 'pendingBasket', 'b1'))).exists(), true);
    });
  });

  it('a stranger cannot approve someone else\'s request', async () => {
    await assertFails(approveAsClient(as(OTHER), 'b1'));
  });

  it('partial fulfilment: 3 requested, 2 in stock, exactly 2 approved', async () => {
    await seed((db) => updateDoc(doc(db, 'product', 'p1'), { units: 2 }));
    const db = as(SELLER);
    const { items } = await approveAsClient(db, 'b1');
    assert.deepEqual(items.map((i) => i.quantity), [2]);
    const p = (await getDoc(doc(db, 'product', 'p1'))).data();
    assert.equal(p.units, 0);
    assert.equal(p.for_sale, false);
  });

  it('a second approval of the same request is rejected', async () => {
    const db = as(SELLER);
    await approveAsClient(db, 'b1');
    await assert.rejects(approveAsClient(db, 'b1'), /already handled/);
    assert.equal((await getDoc(doc(db, 'product', 'p1'))).data().units, 2);
  });
});

describe('concurrent approvals of the same product', () => {
  beforeEach(() =>
    seed(async (db) => {
      await setDoc(doc(db, 'product', 'p1'), productData(db, { units: 5 }));
      await setDoc(doc(db, 'pendingBasket', 'bA'), basketData(db, { qty: 3 }));
      await setDoc(doc(db, 'pendingBasket', 'bB'), basketData(db, { buyer: OTHER, qty: 3 }));
    }),
  );

  it('two racing transactions never oversell: 3 + 2 from a stock of 5', async () => {
    // Two separate client connections for the same seller (two devices).
    const dbA = env.authenticatedContext(SELLER).firestore();
    const dbB = env.authenticatedContext(SELLER).firestore();
    const [a, b] = await Promise.all([approveAsClient(dbA, 'bA'), approveAsClient(dbB, 'bB')]);
    const quantities = [a, b].map((r) => r.items[0].quantity).sort();
    assert.deepEqual(quantities, [2, 3]);
    const p = (await getDoc(doc(dbA, 'product', 'p1'))).data();
    assert.equal(p.units, 0);
    assert.equal(p.psold, 5);
    assert.equal(p.for_sale, false);
    assert.equal((await getDoc(doc(dbA, 'pendingBasket', 'bA'))).exists(), false);
    assert.equal((await getDoc(doc(dbA, 'pendingBasket', 'bB'))).exists(), false);
  });

  it('the old blind-decrement approach is stopped by the rules instead of going negative', async () => {
    const dbA = env.authenticatedContext(SELLER).firestore();
    const dbB = env.authenticatedContext(SELLER).firestore();
    const results = await Promise.allSettled([
      updateDoc(doc(dbA, 'product', 'p1'), { units: increment(-3) }),
      updateDoc(doc(dbB, 'product', 'p1'), { units: increment(-3) }),
    ]);
    assert.equal(results.filter((r) => r.status === 'rejected').length, 1);
    assert.equal((await getDoc(doc(dbA, 'product', 'p1'))).data().units, 2);
  });
});

// ---------------------------------------------------------------------------
// Everything around the marketplace: profiles, reviews, chats, gardens.
// ---------------------------------------------------------------------------

describe('users (profiles)', () => {
  beforeEach(() =>
    seed(async (db) => {
      await setDoc(doc(db, 'users', SELLER), { uid: SELLER, display_name: 'Sam', likes: 0, tsold: 0 });
      await setDoc(doc(db, 'users', BUYER), { uid: BUYER, display_name: 'Bea' });
    }),
  );

  it('signed-in users can see a seller\'s profile; signed-out visitors cannot', async () => {
    await assertSucceeds(getDoc(doc(as(BUYER), 'users', SELLER)));
    await assertFails(getDoc(doc(as(null), 'users', SELLER)));
  });

  it('you can create and edit only your own profile', async () => {
    await assertSucceeds(setDoc(doc(as(OTHER), 'users', OTHER), { uid: OTHER, display_name: 'Oz' }));
    await assertFails(setDoc(doc(as(OTHER), 'users', 'someone_else'), { uid: 'someone_else' }));
    await assertSucceeds(updateDoc(doc(as(BUYER), 'users', BUYER), { city: 'Austin' }));
    await assertFails(updateDoc(doc(as(BUYER), 'users', SELLER), { display_name: 'Hacked' }));
    await assertFails(deleteDoc(doc(as(BUYER), 'users', SELLER)));
  });

  it('you cannot give yourself likes or sales', async () => {
    const db = as(SELLER);
    await assertFails(updateDoc(doc(db, 'users', SELLER), { likes: 999 }));
    await assertFails(updateDoc(doc(db, 'users', SELLER), { tsold: 999 }));
    await assertFails(setDoc(doc(as(OTHER), 'users', OTHER), { uid: OTHER, likes: 50 }));
  });

  it('another user can like a seller exactly once, and change nothing else', async () => {
    const db = as(BUYER);
    const me = userRef(db, BUYER);
    // The two shapes the app sends: first like, then increment.
    await assertSucceeds(updateDoc(doc(db, 'users', SELLER), { likes: 1, likesUsers: arrayUnion(me) }));
    await assertFails(updateDoc(doc(db, 'users', SELLER), { likes: increment(1), likesUsers: arrayUnion(me) }));
    const other = as(OTHER);
    await assertSucceeds(
      updateDoc(doc(other, 'users', SELLER), { likes: increment(1), likesUsers: arrayUnion(userRef(other, OTHER)) }),
    );
    assert.equal((await getDoc(doc(db, 'users', SELLER))).data().likes, 2);
  });

  it('a "like" cannot smuggle in other changes or fake numbers', async () => {
    const db = as(BUYER);
    const me = userRef(db, BUYER);
    await assertFails(updateDoc(doc(db, 'users', SELLER), { likes: 100, likesUsers: arrayUnion(me) }));
    await assertFails(updateDoc(doc(db, 'users', SELLER), { likes: 1, likesUsers: arrayUnion(userRef(db, OTHER)) }));
    await assertFails(
      updateDoc(doc(db, 'users', SELLER), { likes: 1, likesUsers: arrayUnion(me), display_name: 'Hacked' }),
    );
  });
});

describe('reviews', () => {
  const review = (db, { buyer = BUYER, about = SELLER } = {}) => ({
    reviewText: 'Great tomatoes',
    buyer: userRef(db, buyer),
    userRef: userRef(db, about),
    thumbsUp2: true,
  });
  beforeEach(() => seed((db) => setDoc(doc(db, 'reviews', 'r1'), review(db))));

  it('you can only post a review as yourself', async () => {
    const db = as(BUYER);
    await assertSucceeds(setDoc(doc(db, 'reviews', 'mine'), review(db)));
    await assertFails(setDoc(doc(db, 'reviews', 'spoof'), review(db, { buyer: OTHER })));
    const anon = as(null);
    await assertFails(setDoc(doc(anon, 'reviews', 'anon'), review(anon)));
  });

  it('a seller cannot review themselves', async () => {
    const db = as(SELLER);
    await assertFails(setDoc(doc(db, 'reviews', 'self'), review(db, { buyer: SELLER, about: SELLER })));
  });

  it('only the author can edit or delete a review, and cannot re-point it', async () => {
    await assertFails(updateDoc(doc(as(SELLER), 'reviews', 'r1'), { reviewText: 'Best seller ever' }));
    await assertFails(deleteDoc(doc(as(SELLER), 'reviews', 'r1')));
    const db = as(BUYER);
    await assertSucceeds(updateDoc(doc(db, 'reviews', 'r1'), { reviewText: 'Updated' }));
    await assertFails(updateDoc(doc(db, 'reviews', 'r1'), { userRef: userRef(db, OTHER) }));
    await assertSucceeds(deleteDoc(doc(db, 'reviews', 'r1')));
  });

  it('reviews are readable by signed-in users only', async () => {
    await assertSucceeds(getDocs(query(collection(as(OTHER), 'reviews'), where('userRef', '==', userRef(as(OTHER), SELLER)))));
    await assertFails(getDoc(doc(as(null), 'reviews', 'r1')));
  });
});

describe('chats and messages are private to their members', () => {
  const chat = (db, extra = {}) => ({
    users: [userRef(db, SELLER), userRef(db, BUYER)],
    user_a: userRef(db, BUYER),
    user_b: userRef(db, SELLER),
    last_message: '',
    pendingBasket: doc(db, 'pendingBasket', 'b1'),
    group_chat_id: 1234567,
    isListingMessage: true,
    ...extra,
  });
  const message = (db, uid, chatId = 'c1') => ({
    user: userRef(db, uid),
    chat: doc(db, 'chats', chatId),
    text: 'hi',
    timestamp: new Date(),
  });
  beforeEach(() =>
    seed(async (db) => {
      await setDoc(doc(db, 'chats', 'c1'), chat(db));
      await setDoc(doc(db, 'chat_messages', 'm1'), message(db, BUYER));
    }),
  );

  it('members can read their chat; strangers and signed-out visitors cannot', async () => {
    await assertSucceeds(getDoc(doc(as(BUYER), 'chats', 'c1')));
    await assertSucceeds(getDoc(doc(as(SELLER), 'chats', 'c1')));
    await assertFails(getDoc(doc(as(OTHER), 'chats', 'c1')));
    await assertFails(getDoc(doc(as(null), 'chats', 'c1')));
  });

  it('the app\'s chat queries work for members', async () => {
    const db = as(SELLER);
    const me = userRef(db, SELLER);
    // Inbox.
    await assertSucceeds(
      getDocs(query(collection(db, 'chats'), where('users', 'array-contains', me), where('isListingMessage', '==', true))),
    );
    // Chat for a pending request (seller orders page, approve button).
    const forBasket = await assertSucceeds(
      getDocs(
        query(
          collection(db, 'chats'),
          where('pendingBasket', '==', doc(db, 'pendingBasket', 'b1')),
          where('users', 'array-contains', me),
        ),
      ),
    );
    assert.equal(forBasket.size, 1);
    // Chat between a buyer and me (order paid notification).
    await assertSucceeds(
      getDocs(query(collection(db, 'chats'), where('user_a', '==', userRef(db, BUYER)), where('user_b', '==', me))),
    );
    // Group chat lookup.
    await assertSucceeds(
      getDocs(query(collection(db, 'chats'), where('group_chat_id', '==', 1234567), where('users', 'array-contains', me))),
    );
  });

  it('nobody can dump or search other people\'s chats', async () => {
    const db = as(OTHER);
    await assertFails(getDocs(collection(db, 'chats')));
    await assertFails(getDocs(query(collection(db, 'chats'), where('pendingBasket', '==', doc(db, 'pendingBasket', 'b1')))));
    await assertFails(
      getDocs(query(collection(db, 'chats'), where('users', 'array-contains', userRef(db, SELLER)))),
    );
  });

  it('you can only start a chat you are in', async () => {
    const db = as(BUYER);
    await assertSucceeds(setDoc(doc(db, 'chats', 'new'), chat(db)));
    const other = as(OTHER);
    await assertFails(setDoc(doc(other, 'chats', 'spy'), chat(other)));
    const anon = as(null);
    await assertFails(setDoc(doc(anon, 'chats', 'anon'), chat(anon)));
  });

  it('members can update and delete the chat; strangers cannot', async () => {
    const db = as(SELLER);
    await assertSucceeds(updateDoc(doc(db, 'chats', 'c1'), { last_message_seen_by: arrayUnion(userRef(db, SELLER)) }));
    await assertSucceeds(
      updateDoc(doc(db, 'chats', 'c1'), { users: [userRef(db, SELLER), userRef(db, BUYER), userRef(db, OTHER)] }),
    );
    const other = as('nobody_uid');
    await assertFails(updateDoc(doc(other, 'chats', 'c1'), { users: arrayUnion(userRef(other, 'nobody_uid')) }));
    await assertFails(deleteDoc(doc(other, 'chats', 'c1')));
    await assertSucceeds(deleteDoc(doc(as(BUYER), 'chats', 'c1')));
  });

  it('only members can read a chat\'s messages', async () => {
    const thread = (db) =>
      query(collection(db, 'chat_messages'), where('chat', '==', doc(db, 'chats', 'c1')), orderBy('timestamp', 'desc'));
    const mine = await assertSucceeds(getDocs(thread(as(SELLER))));
    assert.equal(mine.size, 1);
    await assertSucceeds(getDoc(doc(as(BUYER), 'chat_messages', 'm1')));
    await assertFails(getDocs(thread(as(OTHER))));
    await assertFails(getDoc(doc(as(OTHER), 'chat_messages', 'm1')));
    await assertFails(getDocs(collection(as(SELLER), 'chat_messages')));
    await assertFails(getDoc(doc(as(null), 'chat_messages', 'm1')));
  });

  it('only members can post, and only as themselves', async () => {
    const db = as(SELLER);
    await assertSucceeds(setDoc(doc(db, 'chat_messages', 'm2'), message(db, SELLER)));
    await assertFails(setDoc(doc(db, 'chat_messages', 'm3'), message(db, BUYER)));
    const other = as(OTHER);
    await assertFails(setDoc(doc(other, 'chat_messages', 'm4'), message(other, OTHER)));
  });

  it('sending a message and updating the chat in one batch works (how the app sends)', async () => {
    const db = as(BUYER);
    const batch = writeBatch(db);
    batch.set(doc(db, 'chat_messages', 'm5'), message(db, BUYER));
    batch.update(doc(db, 'chats', 'c1'), { last_message: 'hi', last_message_sent_by: userRef(db, BUYER) });
    await assertSucceeds(batch.commit());
  });
});

describe('gardens, plants and tasks belong to their owner', () => {
  beforeEach(() =>
    seed(async (db) => {
      await setDoc(doc(db, 'gardens', 'g1'), { uid: SELLER, gardenName: 'Back yard', numPlants: 1 });
      await setDoc(doc(db, 'plants', 'pl1'), { userCreatorID: SELLER, plantSpecies: 'Basil' });
      await setDoc(doc(db, 'gardenTasks', 'gt1'), { uid: SELLER, objective: 'Water' });
      await setDoc(doc(db, 'plantTasks', 'pt1'), { userCreatorID: SELLER, objective: 'Prune' });
    }),
  );

  it('the owner can create, edit and delete', async () => {
    const db = as(SELLER);
    await assertSucceeds(setDoc(doc(db, 'gardens', 'g2'), { uid: SELLER, gardenName: 'Balcony' }));
    await assertSucceeds(updateDoc(doc(db, 'gardens', 'g1'), { numPlants: increment(-1) }));
    await assertSucceeds(updateDoc(doc(db, 'plantTasks', 'pt1'), { completedToday: true }));
    await assertSucceeds(updateDoc(doc(db, 'gardenTasks', 'gt1'), { completedToday: true }));
    await assertSucceeds(deleteDoc(doc(db, 'plants', 'pl1')));
    await assertSucceeds(deleteDoc(doc(db, 'gardens', 'g1')));
  });

  it('other users can look but not touch', async () => {
    const db = as(OTHER);
    await assertSucceeds(getDoc(doc(db, 'gardens', 'g1')));
    await assertFails(updateDoc(doc(db, 'gardens', 'g1'), { gardenName: 'Mine now' }));
    await assertFails(deleteDoc(doc(db, 'gardens', 'g1')));
    await assertFails(deleteDoc(doc(db, 'plants', 'pl1')));
    await assertFails(updateDoc(doc(db, 'plantTasks', 'pt1'), { completedToday: true }));
    await assertFails(setDoc(doc(db, 'gardens', 'fake'), { uid: SELLER, gardenName: 'Not mine' }));
    await assertFails(updateDoc(doc(as(SELLER), 'gardens', 'g1'), { uid: OTHER }));
  });
});

describe('baseline: nothing is open to the internet', () => {
  beforeEach(() =>
    seed(async (db) => {
      await setDoc(doc(db, 'AIsavedChats', 'a1'), { user: userRef(db, BUYER), title: 'Tomato blight' });
      await setDoc(doc(db, 'commonPlants', 'cp1'), { species: 'Basil' });
      await setDoc(doc(db, 'gardens', 'g1'), { uid: SELLER });
      await setDoc(doc(db, 'notificationSettings', 'n1'), { messages: true });
    }),
  );

  it('signed-out visitors can read listings and nothing else', async () => {
    const anon = as(null);
    await assertSucceeds(getDocs(collection(anon, 'product')));
    for (const [col, id] of [
      ['AIsavedChats', 'a1'],
      ['commonPlants', 'cp1'],
      ['gardens', 'g1'],
      ['notificationSettings', 'n1'],
      ['users', BUYER],
    ]) {
      await assertFails(getDoc(doc(anon, col, id)));
      await assertFails(setDoc(doc(anon, col, 'x'), { uid: 'x', hello: 'world' }));
    }
  });

  it('saved AI chats are private to their owner', async () => {
    const db = as(BUYER);
    await assertSucceeds(getDocs(query(collection(db, 'AIsavedChats'), where('user', '==', userRef(db, BUYER)))));
    await assertSucceeds(setDoc(doc(db, 'AIsavedChats', 'a2'), { user: userRef(db, BUYER), title: 'New' }));
    await assertFails(getDoc(doc(as(OTHER), 'AIsavedChats', 'a1')));
    await assertFails(deleteDoc(doc(as(OTHER), 'AIsavedChats', 'a1')));
  });

  it('reference data is read-only from the app', async () => {
    const db = as(BUYER);
    await assertSucceeds(getDoc(doc(db, 'commonPlants', 'cp1')));
    await assertFails(setDoc(doc(db, 'commonPlants', 'junk'), { species: 'Spam' }));
  });

  it('a collection with no rule is denied, even when signed in', async () => {
    const db = as(BUYER);
    await assertFails(getDoc(doc(db, 'someNewCollection', 'x')));
    await assertFails(setDoc(doc(db, 'someNewCollection', 'x'), { a: 1 }));
  });

  it('push notifications can only be queued as yourself', async () => {
    const db = as(BUYER);
    const push = (uid) => ({ notification_title: 'Hi', notification_text: 'x', user_refs: 'users/seller_uid', sender: userRef(db, uid) });
    await assertSucceeds(setDoc(doc(db, 'ff_user_push_notifications', 'n1'), push(BUYER)));
    await assertFails(setDoc(doc(db, 'ff_user_push_notifications', 'n2'), push(SELLER)));
    await assertFails(getDoc(doc(db, 'ff_user_push_notifications', 'n1')));
  });
});
