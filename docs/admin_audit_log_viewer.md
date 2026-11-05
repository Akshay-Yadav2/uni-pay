# Admin Audit Log Viewer

Owner: Akshay Yadav (ay3417)
Feature file: [`features/admin_audit_log_viewer.feature`](../features/admin_audit_log_viewer.feature)
Step definitions: [`features/step_definitions/admin_audit_log_steps.rb`](../features/step_definitions/admin_audit_log_steps.rb)
Screenshots: [`admin_audit_log_viewer_1.jpg`](../features/screenshots/admin_audit_log_viewer_1.jpg), [`admin_audit_log_viewer_2.jpg`](../features/screenshots/admin_audit_log_viewer_2.jpg)

Section 2.8 of the project spec says every login, tier change, transaction and admin
reversal is written to an append-only `audit_logs` table, and that only System
Administrators can read it (section 2.2, RBAC). This feature is the admin page that
lists, filters and opens those entries. It never edits or deletes them.

## User Story 1: Browse the audit log (happy path)
As a System Administrator,
I want to see every audit entry, newest first,
so that I can quickly check what just happened on NYU Pay.

Acceptance criteria:
1. An admin who visits the audit log page sees a table with one row per entry, showing the event, the user's email, the record type and id, the source IP and the time.
2. Rows are ordered newest first: an `auth.login` from 2026-10-24 appears above a `transaction.reversal` from 2026-10-23.
3. The table shows 50 entries per page. With 65 entries, the first page has 50 rows, and "Next" leads to a second page with the rest and a "Previous" link.
4. Each row has a "View" link that opens the entry's detail page.

## User Story 2: Filter and inspect entries
As a System Administrator,
I want to filter the audit log and open a single entry,
so that I can investigate one user or one kind of event without scrolling the whole log.

Acceptance criteria:
1. Choosing `transaction.reversal` in the "Event type" filter and pressing "Filter" leaves exactly 1 row.
2. Filtering by "User email" `ay3417@nyu.edu` with "From" 2026-10-21 and "To" 2026-10-22 leaves exactly the 2 entries in that range (`tier.upgrade` and `transaction.paydrop`).
3. Filters that match nothing show "No audit log entries match these filters" and an empty table.
4. A "To" date before the "From" date is rejected with "End date must be after start date".
5. Opening the `tier.upgrade` entry shows "Source IP: 10.0.0.5", the change `tier` from `free` to `vip`, and a "Back to audit log" link.

## User Story 3: Keep the log private and tamper-proof (sad paths and edge cases)
As a System Administrator,
I want only admins to see the audit log, and nobody to change it,
so that the log can be trusted during an investigation.

Acceptance criteria:
1. A student or a merchant who visits the audit log page sees "You are not authorized to access this page", and no audit table is shown.
2. Each denied visit is itself recorded as an `authorization.denied` audit entry for that user.
3. Students do not see an "Audit Log" link in the navigation bar.
4. The audit log page has no "Delete" button and no "Edit" links; entries are read-only.

## Out of scope
- Exporting the audit log (CSV or PDF).
- Writing audit entries for each feature. The features that cause an event (login, upgrade to VIP, transfers, reversals) record their own entries; this feature only reads them.
- Full-text search over the `audited_changes` column.

## MVC outline
- **Models**
  - `AuditLog` (table `audit_logs`): `user_id` (references `User`), `event:string` (for example `auth.login`, `tier.upgrade`, `transaction.paydrop`, `transaction.reversal`, `authorization.denied`), `record_type:string`, `record_id:integer`, `audited_changes:json` (attribute → [old, new]), `source_ip:string`, `created_at`. The spec's `changes` column is named `audited_changes` because `changes` is already a method on every ActiveRecord model.
  - Validates the presence of `event` and `source_ip`. It is read-only once saved (`readonly?` returns true for persisted rows), so updates and deletes raise an error.
  - Scopes: `newest_first`, `for_event(event)`, `for_email(email)` (joins `users`), `between(from, to)`. A small `AuditLogFilter` form object validates the date range and chains the scopes.
- **Views**
  - `admin/audit_logs/index.html.erb`: the filter form ("Event type" select, "User email", "From" and "To" date fields, "Filter" button), the `#audit-log-table` table, the empty-state message and "Previous"/"Next" pagination links.
  - `admin/audit_logs/show.html.erb`: the entry's event, user, record, "Source IP: …", the `#audit-changes` table (attribute, from, to) and a "Back to audit log" link.
  - The layout's `<nav>` shows the "Audit Log" link only when `current_user.admin?`.
- **Controllers**
  - `Admin::AuditLogsController` with `index` (filter and paginate 50 per page) and `show`. There are no `edit`, `update` or `destroy` routes.
  - A `require_admin` before action (shared with other admin pages, see Abhigam's role-based access feature) redirects non-admins with "You are not authorized to access this page" and writes an `authorization.denied` entry.
