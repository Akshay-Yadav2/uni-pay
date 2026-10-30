# View Transaction History

The wallet page (Hena's view wallet balance feature) only shows the 10 latest entries and has a "View full history" link. That link goes to this page, which shows every entry in the student's wallet.

## User Story 1: Full history
As a student,
I want to see every credit that came in or went out of my wallet,
so that I can check where my credits went.

Acceptance criteria:
1. A student with 3 wallet entries sees all 3 on the history page, newest first. Each row shows the date, the description and the amount with a sign, like "+30" or "-20".
2. After a Free student sends 50 credits to Abhigam, the history shows "Sent to Abhigam Shah" for -50 and a separate "Platform fee" entry for -1.
3. A student only sees their own entries, never another student's.
4. If the student has no entries, the page says "No transactions yet."
5. A visitor who is not signed in is sent to the sign in page.

## User Story 2: Filter by type
As a student,
I want to filter my history to only sent or only received credits,
so that I can quickly find a payment.

Acceptance criteria:
1. Choosing "Sent" shows only credits the student sent.
2. Choosing "Received" shows only credits the student received.
3. If nothing matches the filter, the page says "No transactions match this filter."

## User Story 3: Paging
As a student with a lot of activity,
I want the history split into pages,
so that the page stays quick to load and easy to read.

Acceptance criteria:
1. Each page shows at most 25 entries, newest first.
2. A student with 30 entries sees 25 on the first page and can follow "Next" to see the other 5.
3. A student with exactly 25 entries sees them all on one page, with no "Next" link.

## Out of scope
- Exporting the history to CSV or PDF.
- Searching by recipient name or by date range.
- Admins viewing other students' history (that is the admin audit log feature).

## MVC outline
- **Models:** no new models. This uses Hena's Wallet and LedgerEntry. LedgerEntry already has `amount` (positive in, negative out), `description`, `entry_type` and the `newest_first` scope. It needs one more scope, `of_type(type)`, for the filter. A send creates a `transfer_out` entry for the sender, a `transfer_in` entry for the recipient, and a separate fee entry for Free students.
- **Views:** a `transactions/index` page at `/wallet/transactions` with a type filter ("All", "Sent", "Received", "Event credits") and a "Filter" button, a table of entries (date, description, amount), "Previous" and "Next" links, and the empty messages.
- **Controllers:** a TransactionsController with an index action, under the singular wallet route (`resource :wallet do resources :transactions, only: :index end`). It loads `current_user.wallet.ledger_entries.newest_first`, applies the filter, and pages 25 at a time. Visitors who aren't signed in go to the sign in page. GET /api/v1/transactions from the REST API spec returns the same list as JSON.
