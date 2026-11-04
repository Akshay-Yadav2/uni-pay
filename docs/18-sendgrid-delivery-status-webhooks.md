# 18 - SendGrid Delivery-Status Webhooks

**Author:** Riyansh Sachdev (rs10248)
**External API:** SendGrid Event Webhook (signed with ECDSA)

## Overview

Sending a receipt is not the same as the student receiving it. SendGrid posts delivery
events (`delivered`, `bounce`, `dropped`, `deferred`, `spamreport`) back to the
application, and this feature consumes that webhook so the receipt row reflects what
actually happened to the mail, and so an address that hard-bounces stops being used.
This closes the loop on feature 17 and gives support staff a real answer to "did my
receipt get sent?".

## User Stories

### Story 1 - Record delivery status on the receipt

> As a support admin, I want each receipt to show its delivery status so that I can tell
> a student whether their receipt actually reached their inbox.

Acceptance criteria:

1. A `delivered` event for a known message id sets the receipt's
   `delivery_status` to `delivered` and stores the event timestamp.
2. A `bounce` event sets `delivery_status` to `bounced` and stores the bounce reason.
3. The receipt detail page shows the current delivery status and the time it changed.
4. Events arrive in batches; a single POST containing several events updates every
   receipt it refers to and returns 200.

### Story 2 - Reject webhook posts that are not from SendGrid

> As a security-conscious engineer, I want unsigned or badly signed webhook posts
> rejected so that nobody can forge delivery events for our receipts.

Acceptance criteria:

1. A POST with a missing or invalid `X-Twilio-Email-Event-Webhook-Signature` header is
   rejected with 403 and changes no receipt.
2. Rejected posts are recorded in the audit log with the source IP.
3. The endpoint is exempt from CSRF protection but requires the signature check.
4. A signature older than 10 minutes is treated as invalid (replay protection).

### Story 3 - Suppress an address that hard-bounces

> As a student, I want the system to stop emailing an address that keeps bouncing so
> that my receipts are not silently lost every time.

Acceptance criteria:

1. A `bounce` event with `type: "blocked"` or `"bounce"` marks the address suppressed.
2. A suppressed address is skipped by `DeliverReceiptJob`, and the receipt is marked
   `failed` with "address suppressed".
3. The student sees a banner on the wallet page asking them to update their email.
4. An event for an unknown message id is ignored and still returns 200, so SendGrid does
   not retry it forever.

## Out of Scope

- Open and click tracking events (privacy; we only consume delivery events).
- An admin UI for un-suppressing addresses - for now it is a rails console task.

## MVC Outline

### Models

- `DeliveryEvent` - `receipt_id:integer` (nullable), `provider_message_id:string`,
  `event_type:string`, `reason:string`, `occurred_at:datetime`,
  `payload:jsonb`. `belongs_to :receipt, optional: true`.
- `Receipt` - add `delivery_status:string` (`unknown`, `delivered`, `bounced`,
  `deferred`, `dropped`, `spam`) and `delivery_status_at:datetime`.
- `SuppressedEmail` - `address:string` (unique), `reason:string`,
  `suppressed_at:datetime`.

### Views

- `receipts/show.html.erb` - delivery status, the time it changed, and the bounce
  reason when there is one.
- A shared banner partial on the wallet page for a suppressed address.

### Controllers

- `Webhooks::SendgridEventsController#create` - `skip_before_action :verify_authenticity_token`,
  verifies the signature, then hands the batch to the ingest service. Always 200 for a
  verified post, 403 otherwise.
- `Sendgrid::EventIngest` service - maps each event to its receipt, writes a
  `DeliveryEvent`, updates the receipt, and suppresses hard-bouncing addresses.
- `Sendgrid::SignatureVerifier` - ECDSA verification against the configured public key,
  plus the timestamp window check.
