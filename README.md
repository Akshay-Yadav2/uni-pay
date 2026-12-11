# Uni Pay

[![CI](https://github.com/Akshay-Yadav2/uni-pay/actions/workflows/ci.yml/badge.svg)](https://github.com/Akshay-Yadav2/uni-pay/actions/workflows/ci.yml)
![Ruby 3.4](https://img.shields.io/badge/Ruby-3.4-CC342D?logo=ruby&logoColor=white)
![Rails 8.1](https://img.shields.io/badge/Rails-8.1-D30001?logo=rubyonrails&logoColor=white)
![Postgres](https://img.shields.io/badge/Postgres-Neon-4169E1?logo=postgresql&logoColor=white)
[![Deploy to Render](https://render.com/images/deploy-to-render-button.svg)](https://render.com/deploy?repo=https://github.com/Akshay-Yadav2/uni-pay)

A campus wallet for NYU students. Students earn credits at events, send them to friends,
pay at campus shops and spend them on marketplace rewards. Each campus (Tandon, CAS, Stern,
Abu Dhabi) keeps its own students, events and shops apart, and admins can look across all of them.

It started as our Team G2 project for CS-GY 6063 Software Engineering at NYU Tandon (Fall 2026).
This repo is my copy, where I keep working on it as a personal project.

## What it does

| Who | What they can do |
| --- | --- |
| **Students** | Sign up with an NYU email or Google, get 100 welcome credits, send credits, see history and receipts, top up by card (Stripe), check in to events by QR, redeem rewards, pay in store with a one-time code |
| **VIP students** | Everything above plus **PayDrop**: send credits to a friend standing next to you, matched by location and confirmed with a 6-digit code |
| **Organizers** | Create campus events with QR check-in that pays credits |
| **Merchants** | Run a checkout terminal, list rewards with pictures, see sales metrics |
| **Moderators** | Review disputed transfers and reverse or reject them |
| **Admins** | Approve campus sign-ups, change roles and plans, set daily limits, read the audit log, and see every campus from one picker |

The whole app is also a JSON API (`/api/v1`) with JWT and OAuth sign-in, documented in Swagger at
[`/api-docs`](https://github.com/Akshay-Yadav2/uni-pay/blob/main/swagger/v1/swagger.yaml).
It installs as an app on phones and laptops (PWA).

## Built with

- **Rails 8.1**, Ruby 3.4, Hotwire (Turbo + Stimulus), Importmap, Propshaft
- **Postgres** in production, SQLite locally
- **Stripe** for card top-ups and VIP, **Twilio** for SMS codes, **SendGrid** for receipts
- **Google OAuth** (nyu.edu accounts only), **JWT** (HS256) for the API, **rswag** for Swagger
- **RSpec** (1,400+ examples), **Cucumber** (229 scenarios), RuboCop, Brakeman, bundler-audit in GitHub Actions

## How it fits together

```mermaid
flowchart LR
  B[Browser / PWA] -->|HTML + Turbo| W[Rails controllers]
  M[Mobile or API client] -->|Bearer JWT| A[/api/v1 controllers/]
  W --> S[Services: transfers, PayDrop,<br/>reversals, checkout]
  A --> S
  S --> DB[(Postgres)]
  S --> L[Audit log<br/>append-only]
  S --> X[Stripe · Twilio · SendGrid]
```

A few design choices I'm happy with:

- **Money never goes negative.** Transfers lock both wallets in id order inside one transaction, so
  two transfers at once can't deadlock or double-spend. Reversals refund the fee too.
- **Everything important is audited.** `AuditLog` rows are read-only once saved, and record who did
  what, from which IP.
- **Campus isolation.** Students only see users, events and shops on their own campus. Admins start
  on their own campus and switch to any other, or all of them, with the campus picker.
- **PayDrop** finds people within 50 m (Haversine distance) who shared their location in the last
  5 minutes. The receiver reads out a 6-digit code that expires in 2 minutes and allows 3 tries.

## Run it locally

You need Ruby 3.4 and SQLite. No API keys are needed to try it.

```bash
git clone https://github.com/Akshay-Yadav2/uni-pay.git
```

```bash
cd uni-pay && bin/setup
```

`bin/setup` installs gems, creates and seeds the database, and starts the server at
http://localhost:3000. Next time, start it with `bin/dev`.

### Demo accounts

Seeded locally (and on the demo deploy). The password for all of them is `password123`.

| Email | Role |
| --- | --- |
| `vip.student@nyu.edu` | Student on the VIP plan |
| `free.student@nyu.edu` | Student on the Free plan |
| `organizer@nyu.edu` | Organizer |
| `merchant@nyu.edu` | Merchant (campus cafe) |
| `moderator@nyu.edu` | Moderator |
| `admin@nyu.edu` | Admin (starts on NYU Tandon) |

### Optional keys

Put these in a `.env` file to turn on the real integrations:
`GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`, `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET`,
plus the Twilio and SendGrid settings. The app runs fine without them; those features just stay off.
[docs/COURSE_README.md](docs/COURSE_README.md) has the full setup for each one.

## Tests

```bash
bundle exec rspec
```

```bash
bundle exec cucumber
```

```bash
bin/rubocop && bin/brakeman
```

Features were built test-first: each one landed as a `[RED]` commit with failing specs, then a
`[GREEN]` commit that made them pass, then `[REFACTOR]` if needed.

## The API

Sign in for a token, then send it as `Authorization: Bearer <token>`. Tokens last 1 hour, and
signing out revokes every token for that user.

```bash
curl -s -X POST http://localhost:3000/api/v1/oauth/token \
  -d grant_type=password -d username=vip.student@nyu.edu -d password=password123
```

Then open http://localhost:3000/api-docs, click **Authorize**, paste the token and use
**Try it out** on any endpoint. There are 44 operations across 17 groups: auth, wallets,
transfers, PayDrop, events, marketplace, checkout, disputes, admin and more.

Admin list endpoints take `?campus=<id>` or `?campus=all`:

```bash
curl -s "http://localhost:3000/api/v1/admin/users?campus=all" -H "Authorization: Bearer $TOKEN"
```

## Deploy for free

The app runs on **Render's free web plan** with a **free Neon Postgres** database (Render's own
free Postgres is deleted after 30 days, so Neon holds the data instead).

1. Create a free project on [neon.tech](https://neon.tech) and copy its connection string.
2. Click **Deploy to Render** at the top of this page and sign in to Render.
3. Paste the Neon string into `DATABASE_URL` when Render asks. Leave the Google keys empty
   unless you want Google sign-in.
4. Render builds the app, runs migrations, seeds the campuses and demo accounts, and gives you a URL.

[`render.yaml`](render.yaml) has the whole setup. Things to know about the free plan:

- The app sleeps after 15 minutes without visits, so the first page after that takes about 30 seconds.
- Uploaded pictures are stored on the server's disk, which is wiped on every deploy.
- For Google sign-in, add `https://<your-app>.onrender.com/auth/google_oauth2/callback` as a
  redirect URI in Google Cloud.

## Team

Team G2 built the original app together. Each of us owned features end to end, from specs to
deploy:

- **Akshay Yadav** (me): PayDrop, admin audit log, dispute review and reversals, the Swagger docs
  and `/api/v1` docs, Google sign-in, upcoming events, editing a user's plan and shop, the
  install-app button, the rename to Uni Pay, and (after the course) admins across campuses
- **Jayant Katiyar**: transfers, VIP, history, Stripe, Pay in store, receipts, limits, the redesign
- **Riyansh Sachdev**: SMS verification, SendGrid receipts and webhooks, the Figma restyle, dispute history
- **Vansh Mehta**: marketplace, rewards, campus admins, welcome credits, the PWA, PayDrop location sharing
- **Aayush Savla**: sign-up, login, profiles, JWT login and campus sign-up for the API
- **Manoj Patil**: merchant checkout, merchant metrics, campus events
- **Hena Patel**: wallet balance, event QR credits, tenant isolation, marketplace pictures
- **Abhigam Shah**: the API base, POS payments, payment receipts, ID card authentication

The course write-up, feature docs and wireframes are in [`docs/`](docs). The original README,
with every setup detail, is [docs/COURSE_README.md](docs/COURSE_README.md).
