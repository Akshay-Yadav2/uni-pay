# NYU Pay

NYU Pay is a digital campus wallet built for NYU students.
It allows students to send, earn and spend campus credits.
Students can earn credits by attending campus events and
redeem them through the marketplace.

The application is mobile-friendly. It can also be installed
as an app on a phone or computer with the **Install app**
button (see [Install the App](#install-the-app)).

We developed this project as Team G2 for the CS-GY 6063
Software Engineering course (Fall 2026).

Live Application: https://nyu-pay.vercel.app · [![CI](https://github.com/NYU-CSE-Software-Engineering/cs-gy-6063-f26-team-g2/actions/workflows/ci.yml/badge.svg)](https://github.com/NYU-CSE-Software-Engineering/cs-gy-6063-f26-team-g2/actions/workflows/ci.yml)

## Features

### Students

- Sign up using an NYU email address or Google.
- Get 100 welcome credits the first time they log in.
- Log in and manage personal profiles.
- View wallet balance and transaction history.
- Send credits to other students.
- Filter previous transactions.
- Send credits to nearby students using PayDrop (VIP).
  See [Using PayDrop](#using-paydrop).
- Earn credits by scanning event QR codes.
- Browse marketplace rewards based on membership tier.
- Redeem rewards using available credits.
- Upgrade to NYU Violet VIP using 200 credits or $1.99.
- Verify high-value transfers through SMS.
- Receive payment receipts through email.
- Install NYU Pay as an app on a phone or computer.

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
- SQLite 3 for development and tests, and PostgreSQL
  (Heroku Postgres) in production.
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
  reward redemption and marketplace item creation. Also
  added campus admins for every campus, welcome credits,
  the installable app (PWA) and PayDrop location sharing.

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
- `admin@nyu.edu` - Administrator for NYU Tandon.
- `admin.cas@nyu.edu` - Administrator for NYU CAS.
- `admin.stern@nyu.edu` - Administrator for NYU Stern.
- `admin.abudhabi@nyu.edu` - Administrator for NYU Abu Dhabi.

Admins approve sign-ups only for their own campus, so each campus
has its own admin.

Every account gets 100 welcome credits the first time it logs in,
so the balances above go up by 100 after the first login.

These accounts are seeded in development and test. Production leaves
them out unless the `SEED_DEMO_DATA` config var is `true`, which we
set on Heroku for the class demo:

```bash
heroku config:set SEED_DEMO_DATA=true
```

Heroku seeds the database on every release (`db:migrate && db:seed`),
and the data lives in Heroku Postgres, so it survives restarts.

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

Scenarios tagged `@javascript` run in headless Google Chrome,
so the page's JavaScript runs too. PayDrop's location sharing
is tested this way, with each student's GPS position faked.
These scenarios need Google Chrome installed.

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

Welcome credits are turned off in the test environment
(`config.x.welcome_credits = 0`), because most tests check
exact balances after logging in. Tests for welcome credits
turn them back on with `with_welcome_credits` in RSpec or
the `@welcome_credits` tag in Cucumber. The amount for every
other environment is set in `config/application.rb`.

GitHub Actions runs these checks on every pull request.
We also run the tests locally before pushing changes.

## Contributing

Read [CONTRIBUTING.md](CONTRIBUTING.md) for the team's development workflow,
testing practices and pull request process.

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

## Install the App

NYU Pay is a Progressive Web App (PWA), so it can be
installed like a native app. Use the **Install app** button
at the top right of any page.

- **Chrome or Edge on a computer, or Chrome on Android:**
  click **Install app**, then **Install**. NYU Pay opens in
  its own window. On a Mac it is saved in your home
  folder under **Applications → Chrome Apps**, and it also
  appears in Launchpad and Spotlight.
- **iPhone or iPad:** tap **Install app** to see the steps.
  Tap **Share**, then **Add to Home Screen**.
- **Safari on a Mac:** choose **File → Add to Dock**.

The button is hidden once NYU Pay is installed, and in
browsers that can't install apps, such as Firefox.

To uninstall from Chrome, open NYU Pay, click the **⋮** menu
and choose **Uninstall NYU Pay**, or remove it at
`chrome://apps`.

If the connection drops, the app shows an offline page.
Wallet pages and API responses are never saved on the
device, so balances are always up to date.

The manifest and service worker are in `app/views/pwa/`,
the install button in `app/views/layouts/_install_button.html.erb`
and `app/assets/javascripts/pwa.js`, and the icons in
`public/icons/`.

## Using PayDrop

PayDrop lets a VIP student send credits to a friend standing
next to them, without looking up the friend's email.

1. Both students open **PayDrop** at the same time.
2. Both allow location when the browser asks.
3. Within a few seconds, each appears in the other's
   **nearby** list.
4. The VIP picks the friend, enters an amount and taps
   **Send with PayDrop**.
5. A 6-digit code appears on the friend's screen. The
   friend reads it out and the VIP enters it.
6. The credits are sent. PayDrops over 100 credits also
   need an SMS code.

Things to know:

- Only VIP students can send, but any student can receive.
- Students count as nearby within 15 meters
  (`PaydropPresence::RADIUS_METERS`). Indoors, phone GPS
  can be less accurate, so try near a window if friends
  don't see each other.
- While PayDrop is open, the page shares the phone's location
  every 15 seconds and refreshes the nearby list every 5
  seconds. It stops when the page is closed or in the
  background.
- Location only works over `https://` or on `localhost`.
- If location is blocked, the page explains how to allow it.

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
