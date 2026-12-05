# Upgrade to VIP

Students can upgrade to VIP with 200 campus credits or a $1.99 card payment through Stripe Checkout.

## User Story 1: Upgrade with credits
As a Free student,
I want to upgrade to NYU Violet VIP using my credits,
so that I can send more each day without paying the platform fee.

Acceptance criteria:
1. A Free student with 300 credits presses "Upgrade to VIP" on the membership page. Their tier becomes VIP, their balance becomes 100 credits, and they see "Welcome to NYU Violet VIP".
2. The upgrade shows up in the student's wallet as a "VIP upgrade" entry of -200 credits.
3. An audit log entry records the student's tier change from free to vip.
4. Right after upgrading, the student can send 100 credits in one transfer, which the Free limit of 50 would have blocked.

## User Story 2: Not enough credits
As a Free student without enough credits,
I want to be told how many more credits I need,
so that I know what to do before trying again.

Acceptance criteria:
1. A Free student with 150 credits presses "Upgrade to VIP" and sees "You need 200 credits to upgrade to VIP". Their tier stays free and their balance stays 150.
2. A Free student with exactly 200 credits can upgrade, and ends with 0 credits.
3. A student who is not signed in and visits the membership page is sent to the sign in page.

## User Story 3: Membership page
As a student,
I want to see my current plan and what VIP includes,
so that I can decide whether upgrading is worth it.

Acceptance criteria:
1. A Free student sees "Your plan: Free" and the VIP benefits: "500 credits a day" and "No platform fee".
2. A VIP student sees "Your plan: NYU Violet VIP" and no "Upgrade to VIP" button, so they can't be charged twice.
3. The page shows both prices: "200 credits" and "$1.99 with card".

## User Story 4: Upgrade with a card
As a Free student,
I want to pay $1.99 through Stripe Checkout,
so that I can upgrade without spending campus credits.

Acceptance criteria:
1. Selecting **Pay $1.99 with card** creates a Stripe Checkout session and redirects the student to Stripe.
2. A completed Checkout session upgrades the matching student to VIP. Returning to the success page can also confirm the session.
3. Stripe's `checkout.session.completed` webhook also fulfills the upgrade, so the upgrade does not depend on the student returning to the application.
4. The webhook accepts only payloads signed with `STRIPE_WEBHOOK_SECRET`; invalid or unsigned payloads are rejected.

## Out of scope
- Payment methods other than Stripe Checkout card payment.
- Downgrading from VIP back to Free.
- VIP expiring after a semester.

## MVC outline
- **Models:** the User model has a `tier` column (free or vip), as in the spec. `User#upgrade_to_vip!` checks the Wallet balance, takes 200 credits out, adds a LedgerEntry with entry_type "vip_upgrade" (a new type next to the ones in LedgerEntry) and sets the tier to vip, all in one database transaction. The audited gem records the tier change in `audit_logs`.
- **Views:** a `memberships/show` page at `/membership` with the current plan, a Free vs VIP comparison, both prices and upgrade buttons (hidden for VIP students). A flash message shows the welcome, payment cancellation or error.
- **Controllers:** `MembershipsController#upgrade` calls `upgrade_to_vip!` for credits. `#checkout` starts a Stripe Checkout session and `#checkout_success` confirms the returned session. `Webhooks::StripeEventsController` verifies the Stripe signature and fulfills completed Checkout sessions.
