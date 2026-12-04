# Merchant Vendor Income Metrics

## 1. Design Document

**User Story 1:** As a merchant, I want to view my total daily income so that I can track my daily business performance.

**User Story 2:** As a merchant, I want to filter my income by specific dates so that I can analyze revenue trends over time.

**User Story 3:** As a merchant, I want to see a message when I have zero sales so that I know my dashboard is functioning correctly, even on slow days.

### Acceptance Criteria

- **(Happy Path)** Given a merchant with completed transactions today, when they open the metrics dashboard, "Total income" is the sum of those completed transactions (for example "Total income: 50 credits"). Pending and failed transactions, other merchants' sales and sales from other days are not counted.
- **(Filtering)** Given a start and end date, the dashboard shows only the sales between them, counting both end days, plus an "Income by day" breakdown.
- **(Sad Path)** Given a merchant with no sales in the range, they see "Total income: 0 credits" and a message reading "No sales data available."
- **(Edge Case)** Given an End Date earlier than the Start Date (or a date that cannot be read), the system prevents the search and displays "Invalid date range."

Amounts are shown in credits (for example "50 credits"), not dollars.

**API:** the same report is available as `GET /api/v1/metrics?start_date=&end_date=` for merchant staff (JWT bearer). It returns 401 when not signed in, 403 for non-merchant users and 422 (`invalid_date_range`) for a bad range. See Swagger.

## 2. MVC Outline

**Model**
- `MerchantIncomeReport` (plain Ruby model): takes a merchant and an optional start and end date. It reads days in the campus time zone (`tenant.time_zone`). It answers `total_income`, `sales_count`, `daily_totals`, `recent_sales`, `empty?`, `valid?` and `error_message`. With no dates it covers today; with only an end date it covers that single day; with only a start date it runs to today.
- `Transaction.completed` scope: only completed transactions count as income.
- Uses the `users.merchant_id` link, so merchant staff only ever see their own merchant.

**View**
- `metrics/index.html.erb` with partials `_filter_form` (Start Date, End Date, Filter), `_results` (total, sale count, "No sales data available."), `_daily_totals` and `_sale`.
- A "Metrics" link in the navigation for merchant staff.

**Controller**
- `MetricsController#index` (includes `MerchantOnly`) builds the report from `params[:start_date]` and `params[:end_date]`, and responds 422 with the error when the range is invalid.

**Route:** `GET /metrics` (`resources :metrics, only: [:index]`).

## 3. Test Approach (TDD, Red-Green-Refactor)

- **BDD (outer loop):** `features/merchant_metrics.feature`, with relative dates ("today", "yesterday", "3 days ago") so scenarios never go stale.
- **RSpec:** `spec/models/merchant_income_report_spec.rb`, `spec/models/transaction_scopes_spec.rb`, `spec/requests/metrics_spec.rb`.
- Sad paths: guests, students and unlinked merchant accounts are turned away; no sales; reversed range; unreadable date.
