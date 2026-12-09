# PayDrop Proximity Transfer (VIP only)

Owner: Akshay Yadav (ay3417)
Feature file: [`features/paydrop_proximity_transfer.feature`](../features/paydrop_proximity_transfer.feature)
Step definitions: [`features/step_definitions/paydrop_steps.rb`](../features/step_definitions/paydrop_steps.rb)
Screenshots: [`paydrop_proximity_transfer_1.jpg`](../features/screenshots/paydrop_proximity_transfer_1.jpg), [`paydrop_proximity_transfer_2.jpg`](../features/screenshots/paydrop_proximity_transfer_2.jpg)
Design: [PayDrop Product Design (Figma)](https://www.figma.com/design/7bk4FPotbl1Ugdol7pPLTP/Paydrop-Product-Design?node-id=0-1&p=f)

PayDrop lets an NYU Violet VIP student send credits to someone standing next to them,
without typing a NetID. The sender picks the recipient from a list of Uni Pay users within
15 meters, and the transfer only goes through once the sender enters the 6-digit code shown
on the recipient's phone. This follows the project spec: PayDrop is VIP only (section 2.7),
has no platform fee for VIP, and counts toward the same 500 credit VIP daily limit as regular
sends.

## User Story 1: Send credits to someone nearby (happy path)
As an NYU Violet VIP student,
I want to pick a nearby student from a list and send them credits,
so that I can pay a friend back on the spot without looking up their NetID.

Acceptance criteria:
1. When a VIP student opens the PayDrop page and another Uni Pay user is 10 meters away, that user's name appears in the PayDrop nearby list.
2. After choosing "Maya Rao", entering 25 and pressing "Send with PayDrop", the page shows "Waiting for Maya Rao to confirm" and no credits have moved yet.
3. After the sender enters the code shown on Maya's PayDrop page and presses "Confirm transfer", the page shows "Sent 25 credits to Maya Rao", the sender's balance drops from 200 to 175 and Maya's rises from 50 to 75.
4. A VIP PayDrop of 40 credits shows "Platform fee: 0 credits" and only the 40 credits leave the sender's wallet.

## User Story 2: Only safe, confirmed transfers go through (sad paths)
As a VIP student,
I want PayDrop to refuse transfers that are not allowed or not confirmed,
so that I never send credits to the wrong person or overspend.

Acceptance criteria:
1. A Free tier student who opens the PayDrop page sees "PayDrop is available to NYU Violet VIP members only" and an "Upgrade to VIP" link, and no nearby list is shown.
2. Entering a wrong code ("000000") shows "Incorrect PayDrop code" and neither balance changes.
3. Trying to send 250 credits with a balance of 200 shows "Insufficient balance" and no pending PayDrop request is created.
4. An amount of 0, a negative amount or a fraction (2.5) is rejected with "Amount must be greater than 0" or "Amount must be a whole number".
5. A VIP student who has already sent 480 credits today cannot PayDrop 30 more and sees "Daily transfer limit of 500 credits reached".

## User Story 3: Proximity and timing rules (edge cases)
As a VIP student,
I want the nearby list and the confirmation step to follow clear distance and time rules,
so that PayDrop only matches people who are really next to me and stale requests cannot be used.

Acceptance criteria:
1. A user 40 meters away is not listed; when nobody is within 15 meters the page shows "No Uni Pay users nearby".
2. The signed-in student never appears in their own nearby list, even at 0 meters.
3. A PayDrop request expires 2 minutes after it is started; confirming after 3 minutes shows "This PayDrop request has expired" and the recipient's balance does not change.
4. Three wrong codes in a row cancel the request: the page shows "PayDrop request cancelled after too many attempts" and the request's status becomes "cancelled".
5. A PayDrop over 100 credits (spec section 2.3) also needs an SMS code: after the recipient's code is right, the sender sees "Code sent to ***-***-1234", and the credits only move once the SMS code is verified. Without a verified phone number the PayDrop is refused with "Verify a phone number before sending PayDrops over 100 credits".

## Out of scope
- Real device location and WebSocket push. In this version the browser reports its location to the server and the nearby list is built from the last reported positions; live updates over Action Cable come later.
- Free tier PayDrop. Free students are shown the upgrade message instead.

## MVC outline
- **Models**
  - `PaydropPresence`: `user_id` (unique), `latitude:decimal`, `longitude:decimal`, `last_seen_at:datetime`. A `nearby_for(user, radius: 15)` class method returns other users seen in the last few minutes within the radius (haversine distance), never the user themself.
  - `PaydropRequest`: `sender_id`, `recipient_id` (both `User`), `amount:integer`, `code:string` (shown on the recipient's page, so it is kept as-is and compared with `secure_compare`), `attempts:integer` (default 0), `status:string` (`pending`, `completed`, `expired`, `cancelled`), `expires_at:datetime`, `transfer_id` (set once completed). Validates a whole-number amount greater than 0 and a sender balance that covers it. `confirm!(code)` checks expiry and the code (a 3rd wrong attempt cancels the request) and on success creates the `Transfer`.
  - Reuses `User` (tier must be `vip`), `Wallet` and `Transfer` with `channel: "paydrop"` and `fee: 0`, so the shared daily-limit check (sum of today's completed transfers, 500 for VIP) covers PayDrop as well.
- **Views**
  - `paydrop/show.html.erb`: the nearby list (`#paydrop-nearby`, one radio button per user), an "Amount" field and a "Send with PayDrop" button. When the user is the recipient of a pending request, the page shows the 6-digit code in `#paydrop-code`. Free users see the VIP-only message and an "Upgrade to VIP" link instead of the form.
  - `paydrop_requests/show.html.erb`: "Waiting for <name> to confirm", a "PayDrop code" field and a "Confirm transfer" button, then the "Sent N credits to <name>" and "Platform fee: 0 credits" confirmation.
- **Controllers**
  - `PaydropController#show` builds the nearby list from `PaydropPresence.nearby_for(current_user)`; `#update_location` (PATCH) stores the browser's position.
  - `PaydropRequestsController#create` validates tier, amount, balance and the daily limit and creates a pending request; `#show` shows its status; `#confirm` (POST) calls `confirm!` and redirects with the result.
  - A `require_vip` before action returns the VIP-only message for Free users (403 for the JSON API, matching section 2.7 of the spec).
