# Cloud Functions

## Secrets (required before deploying)

No API key lives in this folder any more. The functions read them at runtime
from Google Secret Manager:

| Secret name              | Used by                                              |
| ------------------------ | ---------------------------------------------------- |
| `STRIPE_SECRET_KEY`      | order checkout, payment confirmation, Stripe proxy calls, `initStripePayment` |
| `STRIPE_TEST_SECRET_KEY` | `initStripeTestPayment`                              |
| `OPENAI_API_KEY`         | the OpenAI proxy calls in `api_manager.js`           |

Set each one once per Firebase project (you are prompted for the value, it is
never written to a file):

```sh
firebase functions:secrets:set STRIPE_SECRET_KEY
firebase functions:secrets:set STRIPE_TEST_SECRET_KEY
firebase functions:secrets:set OPENAI_API_KEY
```

**The keys that used to be hardcoded here are still in the git history, so
they must be treated as leaked.** Roll them in the Stripe and OpenAI
dashboards and store only the new values as secrets. Removing them from the
files does not make the old values safe.

For local emulator runs, put the values in `firebase/functions/.secret.local`
(git-ignored), one `NAME=value` per line.

## Marketplace payments (`order_payments.js`)

- `createOrderCheckoutSession({ orderId, returnUrl? })` - buyer only. Creates
  a Stripe Checkout session priced from the order document (order total plus
  the 30c + 3.4% card fee) and stores the session id on the order.
- `confirmOrderPayment({ orderId })` - buyer or seller. Asks Stripe whether
  that order's session was paid in full and, only then, sets `buyerPaid`.

The Firestore rules no longer let any client write `buyerPaid` or
`stripeSessionID`, so **these functions and the rules must be deployed
together**, along with an app build that calls them.

## Tests

```sh
cd firebase/functions
npm test        # no install, no network: Firestore and Stripe are faked
```
