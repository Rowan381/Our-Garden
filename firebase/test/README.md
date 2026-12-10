# Firestore rules tests

Security-rules tests for every collection defined in `../firestore.rules`. They run against
the **local Firestore emulator only**, under the demo project id
`demo-our-garden`, so they can never touch production data.

## Requirements

- Node 20+
- Java 17+ on your `PATH` (the Firestore emulator is a Java program)

## Run

```sh
cd firebase/test
npm install        # first time only
npm test
```

`npm test` starts the emulator, runs `firestore.rules.test.mjs` with Node's
built-in test runner, and shuts the emulator down again.

## What is covered

Marketplace
- Only a listing's seller can create, update or delete it; `units` can never
  be written below zero (including via `FieldValue.increment`) and `price`
  can never be negative.
- Only the buyer can create a pending basket, and not against themselves;
  buyer and seller can read, edit and delete it; nobody can reassign it.
- An order can only be created by the seller of an existing pending basket,
  with the basket's id, for that basket's buyer, in the same write that
  deletes the basket. It cannot start out paid.
- Nobody can write `buyerPaid`, `stripeSessionID` or the total from the app
  (the Cloud Functions do it); the seller can only attach the drop-off photo.
- The approval transaction used by
  `lib/backend/marketplace/approve_request.dart` succeeds for the seller and is
  refused for the buyer and for strangers.
- Two genuinely concurrent approvals of the same product end at 3 + 2 from a
  stock of 5, never negative.

Everything else
- Profiles: readable when signed in, writable only by their owner; likes and
  sales counts cannot be self-awarded; another user can like a seller once.
- Reviews: posted only as yourself, never about yourself; only the author can
  edit or delete.
- Chats and messages: readable and writable only by the chat's members; the
  app's chat queries are exercised.
- Gardens, plants and tasks: writable only by their owner.
- Signed-out visitors can read listings and nothing else; a collection with
  no rule is denied.
