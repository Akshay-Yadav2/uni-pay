# Merchant Checkout Terminal (Scan Redemption Token)

## 1. Design Document

**User Story 1:** As a merchant, I want to scan a student's redemption token so that I can quickly validate their purchase.

**User Story 2:** As a merchant, I want to see a clear error if a token is already used so that I do not accidentally accept duplicate tokens.

**User Story 3:** As a merchant, I want the system to automatically mark the token as redeemed upon a successful scan so that the transaction is finalized securely.

### Acceptance Criteria

- **(Happy Path)** Given a valid, unused token string, when the merchant submits it, the system displays "Token successfully redeemed.", marks the token as redeemed, and charges the student's wallet.
- **(Sad Path)** Given a token string that was previously redeemed, when the merchant submits it, the system displays a "Token already redeemed." error and charges nobody.
- **(Edge Case)** Given an empty or malformed token string (e.g., special characters only), when submitted, the system displays an "Invalid QR format." error rather than crashing.
- **(Edge Case)** Given a well-formed code that matches no token (or a token held by a student of another campus), the system displays "Token not found."
- **(Edge Case)** Given a token worth more than the student's balance, the system displays "Student does not have enough credits." and leaves the token unused.

## 2. MVC Outline

**Model**
- `RedemptionToken` (`code:string` unique and generated with `has_secure_token`, `amount:integer`, `status:string` = `unused`/`redeemed`, `redeemed_at:datetime`, `user_id` = the student holding it, `merchant_id` = the merchant that redeemed it).
- `RedemptionToken#redeem!(merchant:)` locks the row, refuses a second redemption (`AlreadyRedeemed`), debits the wallet through the existing `Transaction.redeem!` and marks the token redeemed in one database transaction.
- `User#merchant` / `Merchant#staff`: merchant-role users are linked to the merchant they work for (`users.merchant_id`), so a merchant can only ever act for its own business.

**View**
- `merchant_checkouts/new.html.erb`: a "Token Code" text input (simulating the QR scanner) and a "Process Token" button. Success and error messages appear in the layout's flash area.

**Controller / Service**
- `MerchantCheckoutsController` (`new`, `create`) includes the `MerchantOnly` concern, which sends guests to the login page and turns away anyone who is not merchant staff.
- `TokenCheckout` (service) validates the format, finds the token inside the merchant's own campus (tenant), redeems it and returns a result with a message for the controller to render.

**Routes**
- `GET /merchant_checkout/new`, `POST /merchant_checkout` (`resource :merchant_checkout, only: [:new, :create]`).

## 3. Test Approach (TDD, Red-Green-Refactor)

- **BDD (outer loop):** `features/merchant_checkout.feature`, one scenario written first per story, using Capybara through the shared steps and `features/step_definitions/merchant_checkout_steps.rb`.
- **RSpec:** `spec/models/redemption_token_spec.rb`, `spec/models/user_merchant_spec.rb`, `spec/requests/merchant_checkouts_spec.rb`, `spec/services/token_checkout_spec.rb`.
- Every sad path above has both a Cucumber scenario and a request spec.

**API:** `POST /api/v1/merchant_checkouts` with `{ "token_code": "..." }` redeems a token through the same `TokenCheckout` service. Responses: 201 redeemed, 401 not signed in, 403 not merchant staff, 422 with a code of `invalid_token_format`, `token_not_found`, `token_already_redeemed` or `insufficient_credits`. See Swagger.
