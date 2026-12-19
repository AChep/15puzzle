# Donation verification

Donations are disabled by default. The Play build and iOS can enable them with a build-time `--dart-define=PURCHASE_VERIFICATION_URL=https://your-service.example/purchases`. The URL is public configuration. Keep all store credentials on the server. There is no verification server deployed by this project.

The app posts a JSON object over HTTPS and rejects redirects. Fields are `source` (`google_play` or `app_store`), `productId`, nullable `purchaseId`, and `verificationData` (platform server verification payload). Never log receipts or tokens.

The server must validate the payload with the appropriate store, check the expected app, product, environment and completed payment status, and record transactions idempotently. Use the Play purchase token or a verified Apple transaction identifier to handle redeliveries. Follow [Google Play's verification guidance](https://developer.android.com/google/play/billing/security) and [Apple's StoreKit documentation](https://developer.apple.com/documentation/storekit). Return HTTP 200 and JSON containing `verified: true` plus the matching source, productId and purchaseId only for valid transactions. The app calls the store plugin's completion API when required after verification. Coordinate acknowledgement ownership with the server.

Before enabling real checkout, confirm the six non-consumable products in [the compatibility notes](compatibility.md). Use license testers and Apple sandbox to exercise purchase, cancellation, pending payment across restart, duplicate callbacks, invalid receipts, timeout, retry and restore. Confirm transaction completion in the store. Revisit data disclosures before distributing a build with a verifier configured.

On Android, configured Play builds query outstanding purchases on startup and resume, in addition to listening for updates. Pending payments are never acknowledged on this path. Reconcile the acknowledgement state on the backend after verification, including failures that the generic completion API may not surface. Apple restoration is user initiated.
