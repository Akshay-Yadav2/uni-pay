# Feature: View Wallet Balance

**Owner:** Hena Patel (hp2991)
**Feature file:** [`features/view_wallet_balance.feature`](../features/view_wallet_balance.feature)

## Overview

Every NYU Pay student has a credit wallet. Credits are earned by attending campus
events and spent in the marketplace or sent to other students through PayDrop.
The wallet page is the student's home base: it shows how many credits they have,
how their balance changed recently, and how much more they are allowed to send
today based on their subscription tier (Free: 50 credits/day, Pro: 500 credits/day).

## User Stories and Acceptance Criteria

### User Story 1: See my current balance

> As a **student**, I want to **see my current credit balance on my wallet page**
> so that I can **know how many credits I have available to spend or send**.

**Acceptance criteria**

1. A signed-in student who visits `/wallet` sees a page titled "My Wallet".
2. The balance is shown as a whole number of credits with thousands separators
   (e.g. a balance of 1250 is displayed as "1,250 credits").
3. A student with a balance of 0 sees "0 credits" and the message
   "You have no credits yet. Attend a campus event to earn some!" *(edge case)*
4. A visitor who is not signed in is redirected to the sign-in page and sees
   "Please sign in to view your wallet." *(sad path)*
5. A student only ever sees their own wallet; there is no wallet id in the URL
   that could be changed to view someone else's balance.

### User Story 2: Review recent activity

> As a **student**, I want to **see my most recent transactions on my wallet page**
> so that I can **understand how my balance changed**.

**Acceptance criteria**

1. The wallet page lists up to the 10 most recent transactions, newest first.
2. Each row shows the date, a short description (e.g. "Event: HackNYU check-in")
   and a signed amount ("+50" for credits earned, "-20" for credits spent or sent).
3. A student with no transactions sees "No transactions yet." *(edge case)*
4. When a student has more than 10 transactions, only 10 are listed and a
   "View full history" link is shown that leads to the transaction history page.

### User Story 3: Know my daily transfer allowance

> As a **Free or Pro tier student**, I want to **see my tier and how many credits I can
> still send today** so that I can **avoid having a PayDrop transfer rejected**.

**Acceptance criteria**

1. The wallet page shows the student's tier ("Free" or "Pro").
2. The page shows the daily transfer limit for that tier
   ("Daily transfer limit: 50 credits" for Free, "500 credits" for Pro).
3. The page shows the remaining allowance for today, calculated as the daily
   limit minus credits already sent today (e.g. "30 credits left to send today").
4. When the student has already sent their full daily limit, the page shows
   "You have reached today's transfer limit." instead of a remaining amount. *(edge case)*

## MVC Components

### Models

- **Wallet** (new): `user_id:integer` (unique, one wallet per user),
  `balance:integer` (whole credits, default 0, never negative).
  - `belongs_to :user`
  - `formatted_balance` returns e.g. "1,250 credits".
  - `daily_transfer_limit` returns 50 for Free and 500 for Pro users.
  - `remaining_daily_allowance` returns the daily limit minus credits sent today
    (never below 0).
- **User** (from the sign-up/login feature): needs `has_one :wallet` and a
  `tier` attribute (`"free"` or `"pro"`).
- **LedgerEntry** (shared with the transaction features): `wallet_id`,
  `amount:integer` (positive = credit, negative = debit), `description:string`,
  `entry_type:string` (`event_credit`, `transfer_out`, `transfer_in`, `redemption`).
  The wallet balance should always equal the sum of its ledger entries.

### Views

- `wallets/show.html.erb`: the "My Wallet" page with:
  - a balance card (formatted balance, or the zero-balance message),
  - a tier and daily allowance card,
  - a "Recent transactions" table (last 10 entries) with a "View full history" link.

### Controllers

- **WalletsController** with a `show` action, routed as a singular resource
  (`resource :wallet, only: [:show]` → `GET /wallet`).
  - A `before_action` redirects visitors who are not signed in to the sign-in page
    with the flash "Please sign in to view your wallet."
  - Loads `current_user.wallet`, creating an empty wallet (balance 0) the first time
    a student visits.

## Out of Scope

- Sending or receiving credits (covered by the PayDrop and send-credits features).
- The full, paginated transaction history page (owned by the transaction history feature);
  this feature only links to it.
- Real-time balance updates over WebSockets.
