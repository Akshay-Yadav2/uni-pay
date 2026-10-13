## 2.1 Language / Framework

- **Backend Core:** Built on Ruby on Rails 7.1+ configured in hybrid API/Web mode. Rails manages business logic, double-entry ledger transactions, database migrations, authentication, and WebSocket signaling.

- **Web Frontend Interface:** Embedded HTML/ERB administrative portal enhanced with Hotwire (Turbo & Stimulus) for seamless, single-page-like server-rendered updates.

- **Mobile & External API Client Integration:** Mobile clients (React Native / Flutter) and third-party campus tools interact strictly via versioned JSON REST API endpoints (`/api/v1/`). All state mutations require valid JWT bearer tokens issued by the Rails authentication service.
  

2.3 Non-Trivial External API Integration

NYU Pay integrates two complementary third-party external services involving complex two-way data processing:

1. **Twilio Programmable SMS API:**
   1.1 **Workflow:** Intercepts high-value PayDrop transfers (exceeding $100 credits) or out-of-geofence device sessions. Rails dispatches a background job via Sidekiq to trigger Twilio's REST API, issuing a dynamic 6-digit verification code. The user must verify the SMS payload before the database transaction lock is released.

2. **SendGrid Transactional Email & Document API:**
   2.1 **Workflow:** Generates dynamic HTML/PDF payment receipts and marketplace fulfillment vouchers. Handles asynchronous webhook callbacks (Event Webhooks) from SendGrid to record message delivery statuses in the background activity log of Rails.

2.4 Persistent Data Storage & Migrations

1. **Relational Engine:** PostgreSQL 15+ enforces ACID compliance, foreign key constraints, and row-level locking (`SELECT ... FOR UPDATE`) during atomic ledger adjustments.
2.  **Schema Design:** Structured around double-entry bookkeeping (`transactions`, `ledger_entries`, `users`, `tenants`, `marketplace_items`, `events`).
3.   **Migration Strategy:** Database modifications are strictly executed through version-controlled Rails ActiveRecord migrations. Each migration includes explicit `up` and `down` methods or standard `change` definitions to guarantee reversibility across deployment environments.

2.5 Modern Authentication & Security

1. **User Authentication:** Implements Devise coupled with `devise-jwt`. Secure API tokens are stored in client HTTP-only, `SameSite=Strict`, secure cookies or passed via standard `Authorization: Bearer <token>` headers.
2.  **Password Hashing:** Passwords are cryptographically hashed using bcrypt with a configurable work factor (cost parameter = 12).
3.  **Security Controls:**
  3.1 **CORS Handling:** Enforced via `rack-cors` to whitelist explicitly trusted university domain origins.
  3.2 **SQL Injection & XSS Mitigation:** Handled natively by ActiveRecord parameterized queries and Rails HTML escaping.
  3.3 **Rate Limiting:** Enforced at the middleware level via `rack-attack` to prevent brute-force login and API flooding.

## 2.6 Documented RESTful API

- **Architecture:** the Rails backend exposes a JSON REST API under `/api/v1`. The web interface and mobile apps both use it.

- **Routes:**
  - Send credits: POST /api/v1/transactions. Returns 201 on success. Returns 401 if not logged in, 403 if over the limit or not allowed, 404 if the recipient is missing, and 422 if the balance is too low.
  - View history: GET /api/v1/transactions. Returns 200 on success and 401 if not logged in.
  - Upgrade to VIP: PATCH /api/v1/users/:id. Returns 200 on success. Returns 401 if not logged in, 403 if changing another user's tier, 404 if the user is missing, and 422 if the balance is too low.

- **Documentation:** rswag builds the docs from our request tests. They are served as a Swagger page at `/api-docs`. Because the docs come from the tests, and they stay accurate when the API changes. 


## 2.7 Subscription Tiers & Feature Toggling

| Feature Dimension        | Standard Student (Free Tier)                  | NYU Violet VIP (Pro Tier)                                               |
|--------------------------|-----------------------------------------------|-------------------------------------------------------------------------|
| Daily Transfer Limit     | $50.00 credits/day total                      | $500.00 credits/day total (regular sends and PayDrop combined)          |
| Transfer Service Fee     | 2.0% platform fee                             | 0% (Platform fee is waived)                                             |
| Peer to Peer Transfers   | Send credits to other users                   | Send credits to other users                                             |
| PayDrop (proximity pay)  | Not available                                 | Available within a 15 m range, with priority matchmaking                |
| Vendor Access            | Tandon vendors only                           | Vendors across all NYU schools                                          |
| Marketplace Items        | Standard swag and event passes                | Standard items plus exclusive items (limited edition merch, gift cards) |

**Enforcement:**
- **Storage:** each user's tier is a `tier` column on the `users` table (free or vip)
- **Checking:** a Pundit policy checks the user's tier before a transfer or marketplace purchase goes through
- **Daily limit:** the policy sums the user's transactions for the current day from the ledger and compares the total to the tier's limit.
- **Over the limit:** the API returns 403 Forbidden with an error message saying the daily limit has been reached
- **VIP-only features:** the same policy denies PayDrop and non-Tandon vendor purchases for Free users, with a 403 Forbidden error message saying to upgrade to VIP for these features
- **Upgrading:** the student clicks upgrade to VIP and the app flips the tier to vip without a real payment (credits from the wallet is deducted). If the balance is too low, the upgrade fails with a 422 error and the tier stays free

## 2.8 Usage Tracking or Auditing

- **Mechanism:** audited gem writes each audit entry to an append-only `audit_logs` table. Entries are never edited or deleted.

- **Tracked events:**

  | Event type          |             Examples                 |
  |---------------------|--------------------------------------|
  | Authentication      | Logins, failed logins                |
  | Tier changes        | Free to VIP upgrades                 |
  | Transactions        | Every send, plus admin reversals     |
  | External API usage  | Twilio SMS and SendGrid emails sent  |

- **Log entry fields:** `user_id`, `event`, `record_type`, `record_id`, `changes`, `source_ip` and `timestamp`.

- **Access:** only users with the Admin role can read the audit logs. Students and merchants see only their own transaction history through the regular API.

 