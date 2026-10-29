# Feature: View Wallet Balance

Owner: Hena Patel (hp2991)
Feature file: [features/view_wallet_balance.feature](../features/view_wallet_balance.feature)

## Overview

Each student in NYU Pay has a wallet that holds their credits. Students get credits
by going to campus events, and they can spend them in the marketplace or send them
to friends with PayDrop. The wallet page shows the current balance, the latest
transactions, and how many credits the student can still send today. The daily
limit depends on the tier: Free users can send 50 credits a day and Pro users 500.

## User Stories

### Story 1 - Current balance

As a student, I want to see my credit balance on my wallet page so that I can
know how many credits I have to spend or send.

Acceptance criteria:
1. When a signed in student goes to `/wallet` they see a page titled "My Wallet".
2. The balance is shown in credits with commas, so 1250 shows as "1,250 credits".
3. (Edge) If the balance is 0, the page shows "0 credits" and the message
   "You have no credits yet. Attend a campus event to earn some!"
4. (Sad) If someone isn't signed in, they get sent to the sign in page with the
   message "Please sign in to view your wallet."
5. A student can only see their own wallet. The URL doesn't have a wallet id, so
   there's no way to change it and look at someone else's.

### Story 2 - Recent transactions

As a student, I want to see my recent transactions on the wallet page so that I can
understand why my balance changed.

Acceptance criteria:
1. The page lists the 10 latest transactions, newest at the top.
2. Each one shows the date, a description (like "Event: HackNYU check-in") and the
   amount with a sign, e.g. "+50" when credits come in and "-20" when they go out.
3. (Edge) If there are no transactions yet, it says "No transactions yet."
4. (Edge) If there are more than 10, only 10 show up and there is a
   "View full history" link to the transaction history page.

### Story 3 - Daily transfer allowance

As a Free or Pro student, I want to see my tier and how much I can still send today
so that my PayDrop transfers don't get rejected.

Acceptance criteria:
1. The page shows the tier, either "Free" or "Pro".
2. It shows the daily limit for that tier: "Daily transfer limit: 50 credits" for
   Free and 500 credits for Pro.
3. It shows how much is left today, which is the limit minus what was already sent
   today (e.g. "30 credits left to send today").
4. (Edge) If the student already sent their whole limit today, it shows
   "You have reached today's transfer limit." instead of the remaining amount.

## MVC Components

### Models

- **Wallet** (new) - `user_id:integer` (unique, each user has one wallet) and
  `balance:integer` (credits, defaults to 0, can't go negative).
  - `belongs_to :user`
  - `formatted_balance` - gives back something like "1,250 credits"
  - `daily_transfer_limit` - 50 for Free, 500 for Pro
  - `remaining_daily_allowance` - limit minus what was sent today (not below 0)
- **User** (comes from the sign up / login feature) - needs `has_one :wallet` and a
  `tier` field ("free" or "pro").
- **LedgerEntry** (shared with the transaction features) - `wallet_id`,
  `amount:integer` (positive is money in, negative is money out), `description:string`
  and `entry_type:string` (event_credit, transfer_out, transfer_in, redemption).
  The balance should always match the total of the ledger entries.

### Views

- `wallets/show.html.erb` - the My Wallet page. It has a balance box (or the empty
  wallet message), a box with the tier and daily allowance, and a table of the last
  10 transactions with a "View full history" link.

### Controllers

- **WalletsController** with just a `show` action. It's a singular resource
  (`resource :wallet, only: [:show]`), so the URL is `GET /wallet`.
  - A `before_action` sends users who aren't logged in to the sign in page with
    "Please sign in to view your wallet."
  - It loads `current_user.wallet`, and makes an empty wallet the first time a
    student opens the page.

## Out of Scope

- Actually sending or receiving credits (that's the PayDrop / send credits features).
- The full transaction history page with paging. That belongs to the transaction
  history feature; this page only links to it.
- Live balance updates with WebSockets.
