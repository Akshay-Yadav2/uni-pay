# cs-gy-6063-f26-team-g2
# README

# NYU Pay

NYU Pay is a digital campus wallet designed for NYU students.
It allows students to send, earn, and spend campus credits.
Students can also earn rewards by attending campus events and
redeem them through the marketplace.

The application is mobile-friendly and can be added directly
to a phone's home screen.

This project was developed by Team G2 as part of the
CS-GY 6063 Software Engineering course (Fall 2026).

Live Application: https://nyu-pay.vercel.app

## Features

### Students

- Sign up and log in using an NYU email address.
- View wallet balance and transaction history.
- Send credits to other students.
- Filter and track previous transactions.
- Use PayDrop to send credits to nearby users (VIP).
- Earn credits by scanning event QR codes.
- Browse marketplace rewards based on membership tier.
- Redeem rewards using available credits.
- Upgrade to NYU Violet VIP using 200 credits or $1.99.
- Receive SMS verification for high-value transfers.
- Receive transaction receipts through email.

Free plan users have a 2% transfer fee.
Daily transfer limits depend on the membership plan.

### Organizers, Merchants and Administrators

- Create and manage campus events.
- Create marketplace items.
- Process payments through the merchant checkout terminal.
- View merchant income and performance metrics.
- Monitor activities through admin audit logs.
- Manage transaction disputes and reversals.

The application supports multiple campuses, including
Tandon, CAS, Stern and Abu Dhabi.
Each campus can only access its own data.

## Technology Stack

| Technology | Purpose |
| --- | --- |
| Ruby 3.4.9 | Programming language |
| Ruby on Rails | Application framework |
| SQLite 3 | Database |
| Stripe | Card payments |
| Twilio | SMS and phone verification |
| SendGrid | Email receipts |
| Swagger | API documentation |
| RSpec | Automated testing |
| Cucumber | Behavior-driven testing |
| RuboCop | Code quality |
| Brakeman | Security checks |
| GitHub Actions | Continuous integration |

## Team Members and Contributions

| Team Member | Contributions |
| --- | --- |
| Aayush Savla | Sign up, login, logout and profile management |
| Jayant Katiyar | Credit transfers, VIP upgrade and transaction history |
| Vansh Mehta | Marketplace catalog, reward redemption and item creation |
| Abhigam Shah | POS payments and payment receipts |
| Manoj Patil | Merchant checkout, merchant metrics and campus events |
| Riyansh Sachdev | SMS verification, SendGrid receipts and webhooks |
| Hena Patel | Wallet balance, event QR credits and tenant isolation |
| Akshay Yadav | PayDrop, admin audit logs and dispute management |

Detailed feature documentation is available in
[Team Feature Index](docs/team_feature_index.md).

## Getting Started

### Prerequisites

Make sure the following are installed on your system:

- Ruby 3.4.9
- SQLite 3

No additional external services are required to run the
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

This installs the required gems, sets up the database,
loads the seed data and starts the application.

To start the application again later, run:

```bash
bin/dev
```

Open the application at:

http://localhost:3000

To reset the database and reload the seed data:

```bash
bin/rails db:reset
```

## Demo Accounts

The application includes demo accounts for testing
different features and user roles.

All demo accounts use the password `password123`.

| Email | Role | Credits |
| --- | --- | --- |
| free.student@nyu.edu | Free Student | 300 |
| vip.student@nyu.edu | VIP Student | 600 |
| abhi.student@nyu.edu | Free Student | 50 |
| organizer@nyu.edu | Event Organizer | - |
| merchant@nyu.edu | Merchant | - |
| moderator@nyu.edu | Moderator | - |
| admin@nyu.edu | Administrator | - |

Users can also use the **Try the demo** button on the
login page in development mode.

## Environment Variables

External integrations are optional for local development.
The application can run without any API keys.

Create a `.env` file in the root directory to enable
the required integrations.

| Variable | Purpose |
| --- | --- |
| `STRIPE_SECRET_KEY` | Enables card payments for VIP upgrades |
| `STRIPE_WEBHOOK_SECRET` | Verifies Stripe payment webhooks |
| `DEMO_LOGIN_EMAIL` | Sets the default demo account |
| `TWILIO_ACCOUNT_SID` | Twilio account configuration |
| `TWILIO_AUTH_TOKEN` | Twilio authentication |
| `TWILIO_VERIFY_SERVICE_SID` | Phone verification |
| `TWILIO_FROM_NUMBER` | SMS notifications for high-value transfers |
| `SENDGRID_API_KEY` | Enables email services |
| `SENDGRID_FROM_EMAIL` | Sets the sender email address |
| `SENDGRID_WEBHOOK_SIGNING_KEY` | Verifies SendGrid webhooks |

The demo login uses `free.student@nyu.edu` by default
in development. It is disabled in production unless configured.

The `.env` file is ignored by Git.
Never commit API keys or other sensitive information.

## Testing Stripe Payments Locally

Add your Stripe test secret key to the `.env` file.

Use the Stripe CLI to forward payment events:

```bash
stripe listen --events checkout.session.completed --forward-to localhost:3000/webhooks/stripe
```

Copy the generated webhook signing secret into
`STRIPE_WEBHOOK_SECRET`.

Restart the application and log in using the free student
demo account.

Open the Membership page and select
**Pay $1.99 with card**.

Use the following Stripe test card:

- Card number: `4242 4242 4242 4242`
- Expiry date: Any future date
- CVC: Any valid test CVC

Use test keys for local development.

## Running Tests

We use automated tests to check application functionality,
code quality and security.

### RSpec

Used for unit, model and request testing.

```bash
bundle exec rspec
```

### Cucumber

Used to test application features through user scenarios.

```bash
bundle exec cucumber
```

### RuboCop

Used to maintain consistent code quality.

```bash
bin/rubocop
```

### Brakeman

Used to identify potential security issues.

```bash
bin/brakeman
```

The tests use fake gateways for Stripe, Twilio and SendGrid.
External API keys are not required to run the tests.

GitHub Actions runs these checks on every pull request.
Team members should run the tests locally before pushing
their changes.

## Development Workflow

Our team follows Test-Driven Development (TDD) and
Behavior-Driven Development (BDD).

We follow the RED-GREEN-REFACTOR approach.

- **RED:** Write a test that initially fails.
- **GREEN:** Implement the code needed to pass the test.
- **REFACTOR:** Improve the code without breaking the tests.

We use these prefixes in our commit messages:

```text
[RED] Add failing tests
[GREEN] Implement feature
[REFACTOR] Improve code structure
```

## Contributing

1. Create a new branch from `main`.
2. Follow the branch naming convention:

   `feature/<netid>/<short-name>`

3. Implement the feature and add relevant tests.
4. Run all tests before pushing changes.
5. Open a pull request against `main`.
6. Request a review from the team.
7. Merge only after approval and successful CI checks.

## API Documentation

NYU Pay provides a JSON API for its application features.

We use Swagger to document and test the API endpoints.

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

## Deployment

The application is available at:

https://nyu-pay.vercel.app

Production environment variables should be configured
through the hosting dashboard.

These include `RAILS_MASTER_KEY` and any required
Stripe, Twilio or SendGrid keys.

Sensitive information should never be stored in the repository.

Use live Stripe keys only when real payments are required.

<!-- TODO: Add the team's confirmed production deployment steps. -->

### Production Stripe Webhook

Configure the webhook through the Stripe Dashboard.

- Endpoint URL: `https://nyu-pay.vercel.app/webhooks/stripe`
- Event: `checkout.session.completed`

Copy the webhook signing secret into
`STRIPE_WEBHOOK_SECRET` and redeploy the application.

## Install on Your Phone

NYU Pay can be accessed directly from a mobile browser.

1. Open the live application in Safari or Chrome.
2. Open the browser's share or menu options.
3. Select **Add to Home Screen**.
4. Launch NYU Pay from your home screen.

## About the Project

NYU Pay was built to simplify campus transactions and
make student rewards easier to access.

Through this project, our team gained practical experience
in full-stack development, API integration, automated testing,
agile development and collaborative software engineering.

Developed by Team G2.

NYU Tandon School of Engineering | Fall 2026
