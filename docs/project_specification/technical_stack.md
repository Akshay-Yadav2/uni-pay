## 3.0 Technical Stack

| Component | Technology | Selection Rationale |
|---|---|---|
| **Backend Language** | Ruby 3.2+ | Strong domain expressiveness, rapid development velocity, mature ecosystem. |
| **Web Framework** | Ruby on Rails 7.1+ | Robust convention-over-configuration, native WebSocket support (ActionCable), ActiveRecord ORM. |
| **Database** | PostgreSQL 15+ | Enterprise-grade transactional safety, row-level locking, strong multi-tenancy indexing. |
| **In-Memory Cache** | Redis 7.0+ | Fast ephemeral session storage, PayDrop WebSocket matchmaking, Sidekiq job queues. |
| **External APIs** | Twilio & SendGrid | Industry standards for a reliable SMS dispatch and transactional email/PDF distribution. |
| **Authentication** | Devise + `devise-jwt` | Battle-tested security framework implementing standard JWT lifecycle management. |
| **Google Sign-In** | OmniAuth Google OAuth2 | Lets eligible NYU users sign in through Google OAuth. |
| **Card Payments** | Stripe Checkout | Processes the $1.99 VIP card upgrade and verifies its completion by webhook. |
| **Documentation** | Rswag (OpenAPI 3.0) | Automated spec creation driven directly by Rails controller integration tests. |
| **Testing Framework** | RSpec & FactoryBot | Expressive unit, request, and policy testing suite with the automated code coverage tracking. |
