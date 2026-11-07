# ID Card and Face Authentication

## Proposal

Offer an optional passwordless sign-in path for users who have enrolled an NYU
ID card and a device authenticator. The user scans their own ID card first,
then approves the sign-in with the device's platform authenticator (for
example, Face ID, Windows Hello, or an equivalent WebAuthn passkey).

This proposal does not treat a photo of an ID card as proof of identity. The
card scan must be performed by an approved reader or campus identity provider,
and the biometric step must be handled by the operating system's authenticator.
PayDrop should receive only a signed assertion, never raw biometric data.

## Proposed flow

1. The user selects **Sign in with NYU ID card** on the existing login page.
2. PayDrop starts an ID-card scan through the approved campus reader or
   identity-provider integration.
3. After the card is verified, PayDrop requests a WebAuthn platform assertion.
4. The user approves the request with Face ID, Windows Hello, or the device's
   equivalent authenticator.
5. PayDrop verifies both signed responses, creates the normal authenticated
   session, and redirects the user to the dashboard.
6. If either step fails, the user returns to the login page with a generic
   error and can use the existing email/password flow.

## Acceptance criteria

- A registered user can start the ID-card sign-in flow from the login page.
- An unrecognized, expired, or revoked card cannot create a session.
- The biometric prompt is provided by the platform authenticator; PayDrop does
  not access or store face images, biometric templates, or device secrets.
- A valid card scan without a successful platform-authenticator assertion does
  not create a session.
- A cancelled or unavailable biometric prompt leaves the existing login flow
  usable.
- Failed attempts are rate-limited and recorded as authentication audit events.
- The email/password login path remains available as a fallback.

## Test cases

These scenarios are the acceptance-test contract for the future provider and
WebAuthn integration. They should become automated request/system tests once
the provider sandbox is available.

The current branch includes an executable service-level simulation using
injected card-provider, platform-authenticator, and audit-log doubles. Run it
with:

```sh
bundle exec rspec spec/services/id_card_face_authentication_spec.rb
```

This simulation verifies the security boundaries now while keeping real
provider and hardware integration out of the test environment.

### TC-01: Successful card and platform-authenticator sign-in

**Given** a registered user has an active ID card and an enrolled platform
authenticator

**When** the user scans the card and approves the Face ID/Windows Hello prompt

**Then** PayDrop verifies both signed assertions, creates one authenticated
session, and redirects the user to the dashboard.

### TC-02: Unknown, expired, or revoked card

**Given** the card provider reports that the scanned card is unknown, expired,
or revoked

**When** the user attempts ID-card sign-in

**Then** PayDrop does not display the biometric prompt, does not create a
session, applies the authentication rate limit, and shows a generic sign-in
error.

### TC-03: Card succeeds but biometric approval is cancelled

**Given** the card provider has verified the card

**When** the user cancels or dismisses the platform-authenticator prompt

**Then** PayDrop does not create a session, records the failed attempt, and
leaves email/password sign-in available.

### TC-04: Platform authenticator is unavailable

**Given** the device has no enrolled platform authenticator or the browser does
not support WebAuthn

**When** the user starts ID-card sign-in

**Then** PayDrop explains that the device is unsupported and offers the normal
email/password login without exposing provider or credential details.

### TC-05: Replayed or mismatched assertions

**Given** an ID-card assertion or WebAuthn assertion was already used, expired,
or belongs to a different sign-in challenge

**When** the client submits the assertion pair

**Then** PayDrop rejects the request, does not create a session, and records a
security audit event.

### TC-06: Privacy and audit boundaries

**Given** a successful or failed ID-card sign-in attempt

**When** the authentication event is persisted

**Then** the audit record contains the outcome, user/provider reference, and
request metadata only; it does not contain raw card data, face images,
biometric templates, or WebAuthn private-key material.

## TDD delivery plan

The implementation should be delivered as a small vertical slice, with every
step leaving the existing email/password login working.

### RED: write the failing contract tests first

Add request/system tests for TC-01 through TC-06 using test doubles for the
campus card provider and WebAuthn service. The first run should fail because
the ID-card sign-in route, challenge state, and assertion verifier do not yet
exist. The tests must specifically assert that no `session[:user_id]` is set
on every failure path.

The initial RED set should cover:

- successful two-assertion authentication and dashboard redirect;
- invalid, expired, or revoked cards;
- cancelled or unavailable platform authentication;
- replayed or mismatched challenges; and
- audit records that exclude raw card and biometric data.

### REFACTOR: establish small, testable boundaries

Keep the controller responsible only for the HTTP flow. Extract provider
boundaries with narrow interfaces such as:

- `IdCardProvider#verify(scan_request)`;
- `PlatformAuthenticator#verify(challenge, assertion)`; and
- `AuthenticationAuditLogger#record(result)`.

The test suite should use dependency injection or adapters for these services,
so provider failures and WebAuthn responses can be tested deterministically.
Move challenge creation, expiration, and replay protection into a dedicated
service rather than storing trust decisions in controller parameters.

After each refactor, rerun the RED suite. The tests should still fail only for
the missing production behavior, not because the test contract changed.

### GREEN: implement the smallest secure behavior

Implement the happy path behind a feature flag using the provider sandbox:

1. create a short-lived, single-use authentication challenge;
2. verify the ID-card provider response;
3. request and verify the WebAuthn platform assertion;
4. create the normal PayDrop session only after both checks pass; and
5. return a generic failure plus the password fallback for every rejected
   attempt.

The GREEN milestone is complete when TC-01 through TC-06 pass, the existing
login/logout suite remains green, and security checks confirm that no raw card
or biometric data is persisted.

## Implementation boundary

The current service is deliberately not wired into the login controller. The
first production implementation should integrate with the university's
approved identity-card provider and WebAuthn. It should not accept
client-submitted card numbers, uploaded ID images, or a boolean such as
`face_verified` as proof of identity. Hardware/provider integration and
enrollment should be implemented in a follow-up change once the provider
contract and security review are available.
