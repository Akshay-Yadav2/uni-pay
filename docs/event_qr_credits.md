# Feature: Scan an Event QR Code to Earn Credits

**Owner:** Hena Patel (hp2991)
**Feature file:** [`features/event_qr_credits.feature`](../features/event_qr_credits.feature)

## Overview

Organizers create campus events (see [Create Campus Event](./create_campus_event.md)) and
each event gets a QR code. The QR code points to a check-in link for that event. When a
signed-in student opens the link and claims their credits, NYU Pay adds the event's credit
reward to the student's wallet and records it in the ledger. Each student can only claim
once per event, and only while check-in is open.

## User Stories

### Story 1 - Earn credits for attending

As a student, I want to scan an event's QR code and claim credits so that I am
rewarded for going to campus events.

Acceptance criteria:
1. Opening the check-in link shows the event title and how many credits it is worth.
2. Pressing "Claim credits" adds the event's credits to my wallet balance.
3. A ledger entry "Event: <title> check-in" of type `event_credit` is recorded.
4. I see the message "You earned <N> credits for <title>!"

### Story 2 - One claim per event

As a student, I want to be stopped from claiming the same event twice so that
credits stay fair for everyone.

Acceptance criteria:
1. (Edge) If I already checked in, the page says "You already checked in to <title>."
2. My balance does not change on a second attempt and no second ledger entry is created.
3. Two different students can both check in to the same event.

### Story 3 - Clear errors for bad or closed codes

As a student, I want a clear message when a QR code is invalid or check-in has closed
so that I know why I did not get credits.

Acceptance criteria:
1. (Sad) A link with an unknown code shows "This QR code is not valid." with a 404 status.
2. (Edge) After the event's check-in closes, the page shows "Check-in for <title> is closed."
   and no credits are given.
3. (Sad) A visitor who is not signed in is sent to the login page with
   "Please sign in to claim event credits."

## MVC Components

### Models

- **Event** - `title:string`, `event_date:datetime`, `credit_amount:integer` (default 10,
  must be positive), `checkin_token:string` (unique, generated automatically and used in the
  QR code link), `checkin_closes_at:datetime` (check-in is open until this time).
  - `has_many :event_checkins`
  - `checkin_open?` - true until `checkin_closes_at`
  - Shares the `events` table with the Create Campus Event feature (organizer side).
- **EventCheckin** (new) - `user_id`, `event_id`, unique on the pair so a student can only
  claim once.
- **Wallet** - new `credit!(amount, description:)` method that adds credits and writes the
  ledger entry in one database transaction.

### Views

- `checkins/show.html.erb` - event title, credit reward and a "Claim credits" button, or the
  "already checked in" / "closed" message.

### Controllers

- **CheckinsController**
  - `show` (`GET /checkin/:token`) - the page the QR code opens.
  - `create` (`POST /checkin/:token`) - claims the credits.
  - Guests are redirected to the login page.

## Out of Scope

- Generating the QR code image itself (owned by Create Campus Event).
- Location checks (making sure the student is physically at the event).
