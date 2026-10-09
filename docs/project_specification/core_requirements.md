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
