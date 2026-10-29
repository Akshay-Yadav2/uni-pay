1. Design Document 

User Story 1: As a merchant, I want to view my total daily income so that I can track my daily business performance.

User Story 2: As a merchant, I want to filter my income by specific dates so that I can analyze revenue trends over time.

User Story 3: As a merchant, I want to see a message when I have zero sales so that I know my dashboard is functioning correctly, even on slow days.

Acceptance Criteria:

(Happy Path) Given a merchant with past transactions, when they visit the metrics dashboard, the total income correctly sums the completed transactions.

(Sad Path) Given a merchant with no transactions, when they visit the dashboard, they see "$0.00" and a message reading "No sales data available."

(Edge Case) Given a user attempts to filter the metrics where the "End Date" is earlier than the "Start Date", the system prevents the search and displays an "Invalid date range" error.

2. MVC Outline 

Model: A Transaction model with amount:decimal, transaction_date:datetime, and merchant_id:integer attributes.

View: A metrics/dashboard.html.erb view displaying summary statistics, a table of recent transactions, and a date-range filter form.

Controller: A MetricsController with an index action to calculate totals and handle date-filtering logic.
