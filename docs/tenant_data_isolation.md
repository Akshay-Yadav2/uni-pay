# Feature: Tenant Data Isolation

**Owner:** Hena Patel (hp2991)
**Feature file:** [`features/tenant_data_isolation.feature`](../features/tenant_data_isolation.feature)

## Overview

Uni Pay serves several NYU campuses and schools (tenants), such as NYU Tandon and NYU Stern.
Every student and campus event belongs to a tenant. Tenant data isolation makes sure that a
campus admin only sees the students and wallet balances of their own tenant, and that
campus events only pay credits to students of the tenant that runs them. University-wide
events (with no tenant) stay open to everyone.

Creating and managing tenants themselves is owned by the Tenant Management feature; this
feature is about keeping each tenant's data separate.

## User Stories

### Story 1 - Admins only see their own campus

As a campus admin, I want the wallet list to show only students from my tenant so that I
never see balances that belong to another campus.

Acceptance criteria:
1. `/admin/wallets` lists the name, email and balance of every student in my tenant.
2. Students from other tenants are not listed.
3. (Sad) Opening another tenant's wallet directly (`/admin/wallets/:id`) shows
   "Wallet not found." with a 404 status, the same as a wallet that does not exist.

### Story 2 - Only admins can open the admin pages

As a system admin, I want non-admin users blocked from the admin wallet pages so that
students cannot look at other students' balances.

Acceptance criteria:
1. (Sad) A signed-in student who opens `/admin/wallets` is redirected to their wallet with
   "You are not authorized to view that page."
2. (Sad) A visitor who is not signed in is sent to the login page.
3. An admin who has no tenant sees an empty list instead of everyone's wallets.

### Story 3 - Event credits stay inside the tenant

As a campus organizer, I want my event's QR code to only pay students from my campus so
that our credit budget is not spent by other campuses.

Acceptance criteria:
1. (Edge) A Stern student who scans a Tandon event's QR code sees
   "This event is only open to NYU Tandon students." and gets no credits.
2. A Tandon student who scans the same code gets the credits as usual.
3. (Edge) An event with no tenant (university-wide) pays any signed-in student.

## MVC Components

### Models

- **Tenant** (new) - `name:string` (required, unique). `has_many :users`, `has_many :events`.
  Other teammates' features add their own tenant settings (time zone, SMS threshold).
- **User** - new `tenant_id` (optional for now) and `belongs_to :tenant, optional: true`.
- **Event** - new `tenant_id` (optional; empty means university-wide) and
  `open_to?(user)` used by `check_in!`.
- **Wallet** - `for_tenant(tenant)` scope that only returns wallets of that tenant's users.

### Views

- `admin/wallets/index.html.erb` - table of student name, email and balance for the admin's tenant.
- `admin/wallets/show.html.erb` - one student's balance and recent ledger entries.
- `checkins/show.html.erb` - shows the "only open to" message for other tenants.

### Controllers

- **Admin::WalletsController** with `index` and `show`, always loading wallets through
  `Wallet.for_tenant(current_user.tenant)`, plus an admin-only guard.
- **CheckinsController** - uses `Event#check_in!`, which now refuses other tenants.

## Out of Scope

- Creating, renaming and deleting tenants (Tenant Management feature).
- Cross-tenant reporting for super admins.
