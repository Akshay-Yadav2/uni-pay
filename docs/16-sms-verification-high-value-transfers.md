# 16 - SMS Verification for High-Value Transfers (Twilio)

**Author:** Riyansh Sachdev (rs10248)
**External API:** Twilio Programmable SMS / Verify

## Overview

Credit transfers above a tenant-configured threshold (default 500 credits) must be
confirmed with a one-time code sent by SMS to the sender's verified phone number
before the transfer is actually posted to the ledger. This protects a student whose
session has been hijacked from losing a large balance in a single transfer, and it is
the step-up authentication requirement from section 2.3 of the specification.

## User Stories

### Story 1 - Confirm a high-value transfer

> As a student sending a large amount of credits, I want to confirm the transfer with a
> code texted to my phone so that I can be sure nobody else can drain my wallet.

Acceptance criteria:

1. A transfer at or above the tenant's `sms_verification_threshold` is created with
   status `pending_verification` and is **not** reflected in either wallet balance.
2. Submitting the transfer sends exactly one SMS to the sender's verified phone number
   containing a 6-digit code.
3. Entering the correct code marks the transfer `completed`, debits the sender, credits
   the recipient, and shows "Transfer completed".
4. A transfer below the threshold skips verification entirely and posts immediately.

### Story 2 - Reject a bad or expired code

> As a student, I want a wrong verification code to be rejected so that someone who
> guesses at the code cannot push my transfer through.

Acceptance criteria:

1. An incorrect code leaves the transfer in `pending_verification` and shows
   "That code is not correct."
2. A code is only valid for 10 minutes; after that the user is told it expired and is
   offered a resend.
3. After 3 failed attempts the verification is locked and the transfer is cancelled.
4. Balances are unchanged in every failure case.

### Story 3 - Handle Twilio being unavailable

> As a student, I want a clear message when the verification text cannot be sent so that
> I am not left staring at a code entry form for a code that will never arrive.

Acceptance criteria:

1. If the Twilio API returns an error, the transfer is left `pending_verification` and
   the user sees "We could not send your verification code. Please try again."
2. The Twilio error code and message are written to the audit log, without the full
   phone number.
3. A sender with no verified phone number is sent to the profile page instead of being
   charged.
4. Resending a code is rate limited to once every 60 seconds.

## Out of Scope

- Voice-call delivery and WhatsApp channels (SMS only for this iteration).
- Phone number verification itself (owned by the profile feature, story set 04).

## MVC Outline

### Models

- `SmsVerification` - `transfer_id:integer`, `code_digest:string`,
  `phone_last_four:string`, `attempts:integer` (default 0), `expires_at:datetime`,
  `verified_at:datetime`, `provider_sid:string`. `belongs_to :transfer`.
  Validates presence of `code_digest` and `expires_at`; `#expired?`, `#locked?`,
  `#verify(code)`.
- `Transfer` - add `status:string` (enum: `pending_verification`, `completed`,
  `cancelled`, `failed`) and `has_one :sms_verification`.
- `Tenant` - add `sms_verification_threshold:integer`, default 500.
- `User` - add `phone_number:string` and `phone_verified_at:datetime`.

### Views

- `transfers/new.html.erb` - existing transfer form, unchanged.
- `sms_verifications/show.html.erb` - 6-digit code field, "Verify" button, masked
  destination ("Code sent to ***-***-1234"), "Resend code" link, attempts remaining.
- Shared flash partial for the provider-failure and lockout messages.

### Controllers

- `TransfersController#create` - builds the transfer; if the amount is at or above the
  threshold, saves it as `pending_verification` and redirects to the verification page,
  otherwise posts it immediately.
- `SmsVerificationsController#show` / `#update` - renders the code form and checks the
  submitted code; `#create` handles resends.
- `Twilio::VerificationSender` service object - wraps the Twilio REST client, generates
  the code, and returns a result object so the controller never touches Twilio directly.
