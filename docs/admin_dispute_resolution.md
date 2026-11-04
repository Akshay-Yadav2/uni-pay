# Admin Dispute Resolution and Transaction Reversal

Owner: Akshay Yadav (ay3417)
Feature file: [`features/admin_dispute_resolution.feature`](../features/admin_dispute_resolution.feature)
Step definitions: [`features/step_definitions/admin_dispute_steps.rb`](../features/step_definitions/admin_dispute_steps.rb)
Screenshots: [`admin_dispute_resolution_1.jpg`](../features/screenshots/admin_dispute_resolution_1.jpg), [`admin_dispute_resolution_2.jpg`](../features/screenshots/admin_dispute_resolution_2.jpg)

The feature list (section 4.0) and RBAC (section 2.2) give System Administrators the job of
resolving transfer disputes and making ledger corrections. Under this feature, a student who
sent credits by mistake opens a dispute on that transfer. An admin reviews it and either
reverses the transfer, which moves the credits back and records the reversal in the audit log
(section 2.8), or rejects it with a note.

## User Story 1: Open a dispute on a transfer
As a student,
I want to open a dispute on a transfer I made by mistake,
so that an administrator can check it and get my credits back.

Acceptance criteria:
1. A student who opens a dispute on their transfer T-1001 with the reason "Sent to the wrong person" sees "Dispute opened for transfer T-1001", and the transfer now has an open dispute.
2. A dispute without a reason is rejected with "Reason can't be blank" and no dispute is created.
3. A student who was neither the sender nor the recipient of T-1001 sees "You can only dispute your own transfers" and no dispute is created.
4. A transfer that already has an open dispute cannot get a second one: the student sees "This transfer already has an open dispute".

## User Story 2: Resolve a dispute
As a System Administrator,
I want to review an open dispute and either reverse the transfer or reject the dispute,
so that mistakes are fixed and the decision is recorded.

Acceptance criteria:
1. The admin disputes page lists every open dispute with its transfer reference (for example T-1001), and each row has a "Review" link that shows the student's reason.
2. Reversing T-1001 (25 credits from Akshay to Maya) with a resolution note shows "Transfer T-1001 reversed", moves the credits back (Akshay 200 → 225, Maya 50 → 25), sets the transfer's status to "reversed" and the dispute's status to "resolved".
3. Each reversal writes a `transaction.reversal` audit entry for the admin, with record type `Transfer` and the transfer's id.
4. Rejecting the dispute with a note shows "Dispute for transfer T-1001 rejected". No credits move, the transfer stays "completed", the dispute becomes "rejected" and it leaves the open disputes list.

## User Story 3: Reverse safely
As a System Administrator,
I want the reversal to refuse unsafe or repeated actions,
so that a correction never breaks the ledger.

Acceptance criteria:
1. Reversing or rejecting without a resolution note shows "Resolution note can't be blank" and the transfer stays "completed".
2. If the recipient's balance is now lower than the transfer amount (Maya has 10, the transfer was 25), the page shows "Recipient balance is too low to reverse this transfer", no balances change and the dispute stays "open".
3. A transfer that was already reversed shows "This transfer was reversed" and has no "Reverse transaction" button, so it cannot be reversed twice.
4. Students and merchants who visit the admin disputes page see "You are not authorized to access this page" and no disputes list.

## Out of scope
- Partial reversals (returning only part of a transfer).
- Merchant payment corrections. RBAC lets merchants correct their own payments; that belongs to the merchant checkout feature.
- Email notifications about a dispute decision (they can reuse the SendGrid receipts feature later).

## MVC outline
- **Models**
  - `Dispute`: `transfer_id` (references `Transfer`), `opened_by_id` (references `User`), `reason:text`, `status:string` (`open`, `resolved`, `rejected`), `resolution_note:text`, `resolved_by_id` (admin `User`), `resolved_at:datetime`. Validates the presence of `reason`, that the opener is the transfer's sender or recipient, and allows only one `open` dispute per transfer (a validation plus a partial unique index).
  - `Transfer` (shared with the send-credits feature) gains a unique `reference:string` (for example `T-1001`) and the status `reversed`.
  - `TransferReversal`, a service object: `TransferReversal.new(dispute, admin:, note:).call`. In one database transaction it locks both wallets, checks that the recipient still has the amount, moves the credits back with two `LedgerEntry` rows, marks the transfer `reversed` and the dispute `resolved`, and writes the `transaction.reversal` `AuditLog` entry. If any check fails, nothing is saved.
- **Views**
  - `disputes/new.html.erb` (student): the transfer summary, a "Reason" field and an "Open dispute" button.
  - `admin/disputes/index.html.erb`: the `#open-disputes` table (reference, sender, recipient, amount, reason, opened at, "Review" link).
  - `admin/disputes/show.html.erb`: the dispute details, the "Resolution note" field and the "Reverse transaction" / "Reject dispute" buttons.
  - `admin/transfers/show.html.erb`: a transfer's details. A reversed transfer shows "This transfer was reversed" and no reverse button.
- **Controllers**
  - `DisputesController` (nested under `resources :transfers`) with `new` and `create`. It only allows the sender or recipient.
  - `Admin::DisputesController` with `index`, `show`, `reverse` (POST, calls `TransferReversal`) and `reject` (POST).
  - `Admin::TransfersController#show`.
  - Both admin controllers use the shared `require_admin` before action ("You are not authorized to access this page").
