# 17 - Email Receipts for Transactions (SendGrid)

**Author:** Riyansh Sachdev (rs10248)
**External API:** SendGrid v3 Mail Send (dynamic templates)

## Overview

Every posted transaction - a transfer, a marketplace redemption, or a merchant
checkout - produces an emailed receipt rendered from a SendGrid dynamic template.
The receipt is the student's record of the transaction and the merchant's record of
the sale, and it is the second half of the section 2.3 external integration: Twilio
guards the transaction going out, SendGrid confirms it afterwards.

## User Stories

### Story 1 - Receive a receipt after a transaction

> As a student who just spent credits, I want an emailed receipt so that I have a
> record of the transaction outside the application.

Acceptance criteria:

1. Posting a transaction enqueues exactly one `ReceiptMailer` delivery to the actor's
   account email.
2. The receipt subject is "Receipt for your <type> of <amount> credits" and the body
   shows the amount, the counterparty, the timestamp in the tenant's time zone, and the
   transaction reference.
3. A `Receipt` row is created with the SendGrid message id so the receipt can be traced.
4. Receipt delivery happens in a background job, so a slow SendGrid call never blocks
   the transaction from posting.

### Story 2 - Re-send a receipt from the history page

> As a student, I want to re-send a receipt for an older transaction so that I can
> forward it to my club treasurer when I am reimbursed.

Acceptance criteria:

1. Each row on the transaction history page has a "Email receipt" button.
2. Pressing it enqueues a new delivery and shows "Receipt sent to <email>".
3. Re-sends are limited to 5 per transaction per day; beyond that the user sees
   "You have re-sent this receipt too many times today."
4. A student cannot request a receipt for a transaction that is not theirs (404).

### Story 3 - Survive a SendGrid failure without losing the transaction

> As a student, I want my transaction to stand even if the receipt email fails so that
> a problem at the email provider never costs me credits.

Acceptance criteria:

1. A SendGrid 4xx/5xx leaves the transaction `completed` and the receipt
   `status: "failed"` with the provider error recorded.
2. Failed receipts are retried with backoff up to 3 times.
3. A transaction with a failed receipt still appears normally in the history page, with
   a "Receipt not sent" marker.
4. No receipt email is ever sent to an unconfirmed email address.

## Out of Scope

- Monthly statement summaries (separate feature).
- PDF receipt attachments; the receipt is HTML only for this iteration.

## MVC Outline

### Models

- `Receipt` - `transaction_id:integer`, `recipient_email:string`,
  `status:string` (`pending`, `sent`, `failed`), `provider_message_id:string`,
  `error_message:string`, `sent_at:datetime`, `resend_count:integer`.
  `belongs_to :transaction`; scopes `sent`, `failed`.
- `Transaction` - add `has_many :receipts` and `#reference` (a short public id).

### Views

- `receipt_mailer/transaction_receipt.html.erb` - the emailed receipt (also the local
  preview when SendGrid is not configured).
- `transactions/index.html.erb` - add an "Email receipt" button and the
  "Receipt not sent" marker per row.

### Controllers

- `ReceiptsController#create` - re-sends a receipt for a transaction the current user
  owns, enforcing the daily re-send limit.
- `ReceiptMailer#transaction_receipt` - builds the mail.
- `Sendgrid::ReceiptDelivery` service + `DeliverReceiptJob` - call the SendGrid API,
  record the message id, and mark the receipt `sent` or `failed`.
