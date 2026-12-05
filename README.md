# NYU Pay

NYU Pay is a digital campus wallet built for NYU students.
It allows students to send, earn and spend campus credits.
Students can earn credits by attending campus events and
redeem them through the marketplace.

The application is mobile-friendly. It can also be added
to a phone's home screen.

We developed this project as Team G2 for the CS-GY 6063
Software Engineering course (Fall 2026).

Live Application: https://nyu-pay.vercel.app · [![CI](https://github.com/NYU-CSE-Software-Engineering/cs-gy-6063-f26-team-g2/actions/workflows/ci.yml/badge.svg)](https://github.com/NYU-CSE-Software-Engineering/cs-gy-6063-f26-team-g2/actions/workflows/ci.yml)

## Features

### Students

- Sign up using an NYU email address or Google.
- Log in and manage personal profiles.
- View wallet balance and transaction history.
- Send credits to other students.
- Filter previous transactions.
- Send credits to nearby students using PayDrop (VIP).
- Earn credits by scanning event QR codes.
- Browse marketplace rewards based on membership tier.
- Redeem rewards using available credits.
- Upgrade to NYU Violet VIP using 200 credits or $1.99.
- Verify high-value transfers through SMS.
- Receive payment receipts through email.

Free plan users are charged a 2% transfer fee.
Daily transfer limits depend on the membership plan.

### Organizers, Merchants and Administrators

- Create and manage campus events.
- Create marketplace items.
- Process payments through the merchant checkout terminal.
- View merchant income and performance metrics.
- Track activities through admin audit logs.
- Manage transaction disputes and reversals.

NYU Pay supports Tandon, CAS, Stern and Abu Dhabi.
Each campus can only access its own data.

## Technology Stack

We used the following technologies to build and test NYU Pay.

- Ruby 3.4.9 as the programming language.
- Ruby on Rails as the application framework.
- SQLite 3 for database management.
- Google OAuth for Google sign-in.
- Stripe for card payments.
- Twilio for SMS and phone verification.
- SendGrid for email receipts.
- Swagger for API documentation.
- RSpec for automated testing.
- Cucumber for behavior-driven testing.
- RuboCop for code quality.
- Brakeman for security checks.
- GitHub Actions for continuous integration.

## Team Members and Contributions

Each team member was responsible for different features
of the application.

- **Aayush Savla:** Worked on user registration, login,
  logout and profile management.

- **Jayant Katiyar:** Implemented credit transfers,
  VIP membership upgrades, transaction history, Stripe card
  payments and the UI redesign.

- **Vansh Mehta:** Developed the marketplace catalog,
  reward redemption and marketplace item creation.

- **Abhigam Shah:** Worked on POS payments, payment
  receipts, ID card authentication and PayDrop designs.

- **Manoj Patil:** Developed merchant checkout,
  merchant metrics and campus events.

- **Riyansh Sachdev:** Implemented SMS verification,
  SendGrid email receipts and webhooks.

- **Hena Patel:** Worked on wallet balance, event QR
  credits and tenant isolation.

- **Akshay Yadav:** Developed PayDrop, admin audit
  logs, dispute management, Swagger documentation and
  Google sign-in.

Detailed feature documentation can be found in the
[Team Feature Index](docs/team_feature_index.md).

## Roles

| Role | What the role can do |
|---|---|
| Student | Use a wallet, send credits, redeem marketplace items and manage membership. |
| Organizer | Create campus events and issue event check-ins. Administrators also have this access. |
| Merchant | Use the checkout terminal and view merchant metrics when linked to a merchant record. |
| Moderator | Review and resolve transfer disputes. |
| Admin | Manage campus users, wallets, tenants, system parameters, marketplace items, audit logs and disputes. |

The main model relationships are shown in the
[data model diagram](docs/data_model.md).

## Getting Started

### Prerequisites

Before running the application, make sure you have:

- Ruby 3.4.9
- SQLite 3

No additional external services are needed to run the
application locally.

### Installation

Clone the repository:

```bash
git clone https://github.com/NYU-CSE-Software-Engineering/cs-gy-6063-f26-team-g2.git
```

Navigate to the project directory:

```bash
cd cs-gy-6063-f26-team-g2
```

Run the setup command:

```bash
bin/setup
```

This installs the required gems and sets up the database.
It also loads the seed data and starts the application.

To start the application again, run:

```bash
bin/dev
```

Open the application at:

http://localhost:3000

New users can sign up using their nyu.edu email address
or Google.

Google sign-in requires the OAuth credentials mentioned
in the Environment Variables section.

To reset the database and reload the seed data, run:

```bash
bin/rails db:reset
```

Note that this removes existing local database records.

## Test Accounts (Local Only)

We have included test accounts to make local testing easier.
These accounts allow developers to explore different roles
and features.

All test accounts use the password `password123`.

- `free.student@nyu.edu` - Free student with 300 credits.
- `vip.student@nyu.edu` - VIP student with 600 credits.
- `abhi.student@nyu.edu` - Free student with 50 credits.
- `organizer@nyu.edu` - Event organizer.
- `merchant@nyu.edu` - Campus cafe merchant.
- `moderator@nyu.edu` - Moderator.
- `admin@nyu.edu` - Administrator.

These accounts are only seeded in the development environment.
They are not available in production.

Real users must create their own accounts using an NYU
email address or Google.

## Environment Variables

The application can run locally without external API keys.
These keys are only needed to enable specific integrations.

Create a `.env` file in the root directory of the project.

### Google OAuth

- `GOOGLE_CLIENT_ID` identifies the Google OAuth application.
- `GOOGLE_CLIENT_SECRET` is used for Google OAuth authentication.

These credentials are required to enable Google sign-in.

Configure the following authorized redirect URI in the
Google Cloud Console:

```text
<host>/auth/google_oauth2/callback
```

For local development, use:

```text
http://localhost:3000/auth/google_oauth2/callback
```

For production, use:

```text
https://nyu-pay.vercel.app/auth/google_oauth2/callback
```

### Stripe

- `STRIPE_SECRET_KEY` enables card payments for VIP upgrades.
- `STRIPE_WEBHOOK_SECRET` verifies Stripe payment webhooks.

Use Stripe test keys during local development.

### Twilio

- `TWILIO_ACCOUNT_SID` identifies the Twilio account.
- `TWILIO_AUTH_TOKEN` is used for authentication.
- `TWILIO_VERIFY_SERVICE_SID` enables phone verification.
- `TWILIO_FROM_NUMBER` sends SMS notifications for
  high-value transfers.

### SendGrid

- `SENDGRID_API_KEY` enables email services.
- `SENDGRID_FROM_EMAIL` specifies the sender email address.
- Reset and email confirmation links use `https://nyu-pay.vercel.app` in production.
  Set `APP_HOST` to the deployed domain if it changes.
- `SENDGRID_WEBHOOK_SIGNING_KEY` verifies delivery webhooks.

The `.env` file is ignored by Git.
Never commit API keys or sensitive information.

## Testing Stripe Payments Locally

Add your Stripe test secret key to the `.env` file.

Use the Stripe CLI to forward payment events to the
local application.

```bash
stripe listen --events checkout.session.completed --forward-to localhost:3000/webhooks/stripe
```

Copy the generated webhook signing secret into
`STRIPE_WEBHOOK_SECRET`.

Restart the application and log in using the free
student test account.

Go to the Membership page and select
**Pay $1.99 with card**.

Use the following Stripe test card details:

- Card number: `4242 4242 4242 4242`
- Expiry date: Any future date.
- CVC: Any valid test CVC.

Always use test keys when testing payments locally.

## Troubleshooting

| Problem | What to check |
|---|---|
| Local database needs a fresh start | Run `bin/rails db:reset`. This deletes existing local database data and reloads the seed data. |
| Stripe webhook does not fire locally | Run `stripe listen --events checkout.session.completed --forward-to localhost:3000/webhooks/stripe`, then put its generated signing secret in `STRIPE_WEBHOOK_SECRET` and restart the app. |
| Google shows `redirect_uri_mismatch` | Add the exact callback URL, `<host>/auth/google_oauth2/callback`, to the Google OAuth application's authorized redirect URIs. Use `http://localhost:3000/auth/google_oauth2/callback` locally. |
| An integration feature is unavailable | Check that its required environment variables are present, then restart the app. Google sign-in needs `GOOGLE_CLIENT_ID` and `GOOGLE_CLIENT_SECRET`; card payments need `STRIPE_SECRET_KEY` and `STRIPE_WEBHOOK_SECRET`. Never commit these values. |

## Running Tests

Testing was an important part of our development process.
We used automated tests to check functionality,
code quality and security.

### RSpec

We use RSpec for unit, model and API request testing.

```bash
bundle exec rspec
```

### Cucumber

We use Cucumber to test features through user scenarios.
This helps us verify the expected behavior of the application.

```bash
bundle exec cucumber
```

### RuboCop

We use RuboCop to maintain consistent coding standards.

```bash
bin/rubocop
```

### Brakeman

We use Brakeman to identify potential security issues.

```bash
bin/brakeman
```

Our tests use fake gateways for Stripe, Twilio and SendGrid.
No external API keys are required to run these tests.

GitHub Actions runs these checks on every pull request.
We also run the tests locally before pushing changes.

## Development Workflow

Our team follows Test-Driven Development (TDD) and
Behavior-Driven Development (BDD).

We use the RED-GREEN-REFACTOR approach.

- **RED:** Write a test that fails.
- **GREEN:** Write the code needed to pass the test.
- **REFACTOR:** Improve the code while keeping the tests passing.

We use the following prefixes in our commit messages:

```text
[RED] Add failing tests
[GREEN] Implement feature
[REFACTOR] Improve code structure
```

This approach helps us maintain code quality.
It also makes changes easier to review and test.

## Contributing

We follow a branch-based development workflow.

1. Create a new branch from `main`.
2. Follow the branch naming convention:

   `feature/<netid>/<short-name>`

3. Implement the feature and add relevant tests.
4. Run the tests locally.
5. Push the changes to GitHub.
6. Open a pull request against `main`.
7. Request a review from the team.
8. Merge only after approval and successful CI checks.

## API Documentation

NYU Pay provides JSON API endpoints for its features.
We use Swagger to document and test these endpoints.

Start the application and visit:

http://localhost:3000/api-docs

The Swagger specification is available at:

```text
swagger/v1/swagger.yaml
```

The API request specs are available at:

```text
spec/requests/api/
```

The Swagger documentation is generated from the API
request specs.

### Main API endpoints

All endpoints below are under `/api/v1`. API endpoints use a Bearer token unless noted.

| Method | Endpoint | Purpose | Authentication required |
|---|---|---|---|
| POST | `/session` | Sign in and create an API session. | No |
| DELETE | `/session` | Sign out of the API session. | Bearer token |
| POST | `/oauth/token` | Obtain an API access token with NYU credentials. | No |
| GET | `/wallet` | Get the signed-in user's wallet. | Bearer token |
| POST | `/transfers` | Send credits to another user. | Bearer token |
| GET | `/transactions` | List the signed-in user's transactions. | Bearer token |
| GET / POST | `/checkins/:token` | View or complete an event check-in. | Bearer token |
| GET / POST | `/marketplace_items` | Browse marketplace items or create one. | Bearer token; POST is admin-only |
| POST | `/merchant_checkouts` | Process a merchant checkout. | Bearer token; merchant staff only |
| GET | `/metrics` | View merchant metrics. | Bearer token; merchant staff only |
| GET / POST | `/events/:id`, `/events` | View an event or create one. | Bearer token; POST is organizer or admin only |
| GET | `/admin/wallets` | List campus wallets. | Bearer token; admin only |
| GET | `/audit_logs` | View audit records. | Bearer token; admin only |
| GET / POST | `/disputes`, `/disputes/:id/reverse`, `/disputes/:id/reject` | Review and resolve transfer disputes. | Bearer token; dispute actions are moderator or admin only |

## Deployment

The live application is available at:

https://nyu-pay.vercel.app

Production environment variables are configured through
the hosting dashboard.

These include `RAILS_MASTER_KEY` and any required
Google OAuth, Stripe, Twilio or SendGrid keys.

Sensitive information should never be stored in
the GitHub repository.

Live Stripe keys should only be used when real
payments are required.

<!-- TODO: Add the confirmed production deployment steps. -->

### Production Stripe Webhook

Open the Stripe Dashboard and navigate to the
Webhooks section.

Add a webhook endpoint using the following details:

- Endpoint URL: `https://nyu-pay.vercel.app/webhooks/stripe`
- Event: `checkout.session.completed`

Copy the webhook signing secret into
`STRIPE_WEBHOOK_SECRET`.

Redeploy the application after updating the configuration.

## Install on Your Phone

NYU Pay can also be used directly from a mobile device.

1. Open the live application in Safari or Chrome.
2. Open the browser's share or menu options.
3. Select **Add to Home Screen**.
4. Launch NYU Pay from your phone's home screen.

## About the Project

We built NYU Pay to make campus transactions simpler.
Our goal was to create a platform where students could
easily earn, send and spend campus credits.

Throughout this project, we gained hands-on experience
in full-stack development, API integration and testing.

We also learned how to work as a team, review code,
manage GitHub branches and follow agile development
practices.

Developed by Team G2.

NYU Tandon School of Engineering | Fall 2026
