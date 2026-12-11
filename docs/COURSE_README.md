# Uni Pay

Uni Pay is a digital campus wallet built for NYU students.
It allows students to send, earn and spend campus credits.
Students can earn credits by attending campus events and
redeem them through the marketplace.

The application is mobile-friendly. It can also be installed
as an app on a phone or computer with the **Install app**
button (see [Install the App](#install-the-app)).

We developed this project as Team G2 for the CS-GY 6063
Software Engineering course (Fall 2026).

Live Application: https://uni-pay-d5582421021c.herokuapp.com · [![CI](https://github.com/NYU-CSE-Software-Engineering/cs-gy-6063-f26-team-g2/actions/workflows/ci.yml/badge.svg)](https://github.com/NYU-CSE-Software-Engineering/cs-gy-6063-f26-team-g2/actions/workflows/ci.yml)

## Features

### Students

- Sign up using an NYU email address or Google.
- Get a welcome email after signing up.
- Get 100 welcome credits once their campus is approved.
- Log in and manage personal profiles. The profile shows
  their role and plan.
- View wallet balance and transaction history.
- Add money to the wallet by card. $1 buys 10 credits.
- Send credits to other students by email or name.
- Filter previous transactions.
- Send credits to nearby students using PayDrop (VIP).
  The receiver's code and a "Payment received" message pop
  up on screen. See [Using PayDrop](#using-paydrop).
- See their campus's upcoming events.
- Earn credits by scanning event QR codes.
- Browse marketplace rewards based on membership tier.
- Redeem rewards using available credits. A popup confirms
  the reward and shows its QR code behind **View QR**.
- Get an email with the reward's QR code after redeeming.
  Show the QR code to collect the reward.
- Find every payment in **Receipts**: shop payments, rewards,
  card top-ups and VIP. Rewards keep their **View QR** button.
- Pay at a campus shop with Pay in store: get a one-time
  8-character code and QR code (valid for 10 minutes) and show
  it to the cashier.
- Upgrade to NYU Violet VIP using 200 credits or $1.99.
  VIP is only for students and organizers.
- Verify high-value transfers through SMS.
- Receive full payment receipts through email.
- Install Uni Pay as an app on a phone or computer.

Free plan users are charged a 2% transfer fee.
Daily transfer limits depend on the membership plan.
Admins can change these limits.

### Organizers, Merchants and Administrators

- Create and manage campus events.
- Create marketplace items. Drag a picture onto the form to
  add a photo.
- Process payments through the merchant checkout terminal by
  scanning or typing a student's Pay in store code.
- Receive shop payments in the merchant's wallet. The
  terminal lists today's payments and who paid.
- View merchant income and performance metrics.
- Change a user's role and plan, and link merchants to a
  shop.
- Send students any number of credits as an admin, with no
  fee, phone code or daily limit.
- Track activities through admin audit logs.
- Manage transaction disputes and reversals.
- Look back at decided disputes in the dispute history.

Uni Pay supports Tandon, CAS, Stern and Abu Dhabi.
Each campus can only access its own data.

## Technology Stack

We used the following technologies to build and test Uni Pay.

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
  payments and the UI redesign. Also added money by card,
  Pay in store codes, receipts for every payment, merchant
  wallets, staff credits and editable daily limits.

- **Vansh Mehta:** Developed the marketplace catalog,
  reward redemption and marketplace item creation. Also
  added campus admins for every campus, welcome credits,
  the installable app (PWA), PayDrop location sharing,
  the reward confirmation email and popup with QR codes,
  and the Google sign-in setup.

- **Abhigam Shah:** Worked on POS payments, payment
  receipts, ID card authentication and PayDrop designs.

- **Manoj Patil:** Developed merchant checkout,
  merchant metrics, campus events and the role on the
  profile page.

- **Riyansh Sachdev:** Implemented SMS verification,
  SendGrid email receipts and webhooks. Also restyled the
  app to match the Figma design, and added the welcome
  email, full email receipts and the dispute history.

- **Hena Patel:** Worked on wallet balance, event QR
  credits and tenant isolation. Also added pictures on
  marketplace items and moved CI to the course runners.

- **Akshay Yadav:** Developed PayDrop, admin audit
  logs, dispute management, Swagger documentation and
  Google sign-in. Also added upcoming events, the Install
  app button in every browser, editing a user's plan and
  shop, and the rename to Uni Pay.

Detailed feature documentation can be found in the
[Team Feature Index](docs/team_feature_index.md).

## Roles

- **Student:** uses a wallet, sends credits, redeems
  marketplace items and manages their membership.
- **Organizer:** creates campus events and issues event
  check-ins. Administrators can do this too.
- **Merchant:** uses the checkout terminal and views
  merchant metrics, once linked to a shop. Shop payments
  go into the merchant's wallet.
- **Moderator:** reviews and resolves transfer disputes.
  Moderators hold no credits.
- **Admin:** manages campus users, wallets, tenants,
  system parameters, marketplace items, audit logs and
  disputes. Admins have unlimited credits, shown as ∞.

Staff see their role on the dashboard and profile instead
of a plan.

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

Students, organizers and merchants get 100 welcome credits
the first time they log in with a campus. So their balances
above go up by 100 after the first login. Moderators get no
credits, and admins have unlimited credits.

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
https://uni-pay-d5582421021c.herokuapp.com/auth/google_oauth2/callback
```

The keys come from the **NYU Pay** project in Google Cloud
(project ID `nyu-pay-517200`, owned by Vansh). Its web client
is called **NYU Pay web**. Google's sign-in page shows the app
as **Uni Pay**. The client already allows both callback URLs
above, plus the older `https://nyu-pay.vercel.app` one.

- In production, set the two keys as Heroku config vars.
  Heroku restarts the app with the new values. Never commit
  them to the repo.
- The app is in Google's **Testing** mode. Only accounts on
  its test-user list can sign in with Google. The eight team
  members' NYU accounts are on the list.
- To let someone else sign in with Google, such as the
  professor or a TA, ask Vansh to add their NYU email under
  Google Auth Platform > Audience > Test users. The list
  holds up to 100 accounts.
- Opening Google sign-in to every NYU student requires
  publishing the app. Google only allows that once the app
  has a public privacy policy page.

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
- Links in emails use `https://uni-pay-d5582421021c.herokuapp.com` in production.
  Set `APP_HOST` to the deployed domain if it changes.
- `SENDGRID_WEBHOOK_PUBLIC_KEY` verifies delivery webhooks.
- Without the SendGrid keys, `GMAIL_ADDRESS` and `GMAIL_APP_PASSWORD` send the same
  emails through Gmail. Heroku uses Gmail at the moment, with SendGrid as the backup.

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

- **The local database needs a fresh start.** Run
  `bin/rails db:reset`. This deletes the local data and
  reloads the seed data.
- **The Stripe webhook doesn't fire locally.** Run
  `stripe listen --events checkout.session.completed --forward-to localhost:3000/webhooks/stripe`.
  Put the signing secret it prints in
  `STRIPE_WEBHOOK_SECRET`, then restart the app.
- **Google shows `redirect_uri_mismatch`.** Add the exact
  callback URL, `<host>/auth/google_oauth2/callback`, to the
  Google OAuth app's authorized redirect URIs. Locally, use
  `http://localhost:3000/auth/google_oauth2/callback`.
  Google can take a few minutes to apply the change. If the
  Heroku app gets a new address, ask Vansh to add its
  callback URL.
- **An integration doesn't work.** Check that its
  environment variables are set, then restart the app.
  Google sign-in needs `GOOGLE_CLIENT_ID` and
  `GOOGLE_CLIENT_SECRET`. Card payments need
  `STRIPE_SECRET_KEY` and `STRIPE_WEBHOOK_SECRET`. Never
  commit these values.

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

Uni Pay provides JSON API endpoints for its features.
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

All endpoints below are under `/api/v1`. They need a
Bearer token unless noted.

**Signing in**

- `POST /session` signs in and creates an API session. No
  token needed.
- `DELETE /session` signs out of the API session.
- `POST /oauth/token` gets an API access token with NYU
  credentials. No token needed.

**Wallet and transfers**

- `GET /wallet` returns the signed-in user's wallet.
- `POST /transfers` sends credits to another user.
- `GET /transactions` lists the signed-in user's
  transactions.
- `GET /receipts` lists the signed-in user's receipts.
- `POST /pay_in_store_codes` creates a one-time Pay in
  store code.

**Events and marketplace**

- `GET` and `POST /checkins/:token` view or complete an
  event check-in.
- `GET /upcoming_events` lists the campus's upcoming
  events.
- `GET /marketplace_items` lists marketplace items.
  `POST` creates one and is admin only.
- `POST /marketplace_items/:id/redemption` redeems a
  reward.
- `GET /events/:id` shows an event. `POST /events` creates
  one and is organizer or admin only.

**Merchants**

- `POST /merchant_checkouts` processes a merchant checkout.
  Merchant staff only.
- `GET /metrics` shows merchant metrics. Merchant staff only.

**Admin and disputes**

- `GET /admin/users` lists campus users.
  `PATCH /admin/users/:id` changes a user's role, plan or
  shop. Admin only.
- `GET /admin/wallets` lists campus wallets. Admin only.
- `GET /audit_logs` shows audit records. Admin only.
- `GET /disputes` lists transfer disputes.
  `POST /disputes/:id/reverse` and
  `POST /disputes/:id/reject` resolve one. Resolving is
  moderator or admin only.

## Deployment

The live application runs on Heroku:

https://uni-pay-d5582421021c.herokuapp.com

Its data is stored in Heroku Postgres. Every release runs
`db:migrate` and `db:seed` first (see the `Procfile`).

Production settings are Heroku config vars. They include
`RAILS_MASTER_KEY` and any Google OAuth, Stripe, Twilio,
SendGrid or Gmail keys.

Sensitive information should never be stored in
the GitHub repository.

Live Stripe keys should only be used when real
payments are required.

An older copy of the app still runs at
https://nyu-pay.vercel.app. It is not updated from `main`.

### Production Stripe Webhook

Open the Stripe Dashboard and navigate to the
Webhooks section.

Add a webhook endpoint using the following details:

- Endpoint URL: `https://uni-pay-d5582421021c.herokuapp.com/webhooks/stripe`
- Event: `checkout.session.completed`

Copy the webhook signing secret into
`STRIPE_WEBHOOK_SECRET`.

Heroku restarts the application after the config var
changes.

## Install the App

Uni Pay is a Progressive Web App (PWA), so it can be
installed like a native app. Use the **Install app** button
at the top right of any page.

- **Chrome or Edge on a computer, or Chrome on Android:**
  click **Install app**, then **Install**. Uni Pay opens in
  its own window. On a Mac it is saved in your home
  folder under **Applications → Chrome Apps**, and it also
  appears in Launchpad and Spotlight.
- **iPhone or iPad:** tap **Install app** to see the steps.
  Tap **Share**, then **Add to Home Screen**.
- **Safari on a Mac:** choose **File → Add to Dock**.
- **Other browsers, such as Firefox:** tap **Install app**
  to see the steps for that browser.

The button shows in every browser and is hidden once Uni Pay
is installed. If the browser can't open its own install
prompt, the button shows the steps instead.

To uninstall from Chrome, open Uni Pay, click the **⋮** menu
and choose **Uninstall Uni Pay**, or remove it at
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
- Students count as nearby within 50 meters
  (`PaydropPresence::RADIUS_METERS`). Indoors, phone GPS
  is often 20 to 50 meters off, so a smaller radius missed
  friends standing side by side. If they still don't see
  each other, try near a window.
- While PayDrop is open, the page shares the phone's location
  every 15 seconds and refreshes the nearby list every 5
  seconds. It stops when the page is closed or in the
  background.
- Location only works over `https://` or on `localhost`.
- If location is blocked, the page explains how to allow it.

## About the Project

We built Uni Pay to make campus transactions simpler.
Our goal was to create a platform where students could
easily earn, send and spend campus credits.

Throughout this project, we gained hands-on experience
in full-stack development, API integration and testing.

We also learned how to work as a team, review code,
manage GitHub branches and follow agile development
practices.

Developed by Team G2.

NYU Tandon School of Engineering | Fall 2026
