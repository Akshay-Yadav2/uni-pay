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

## Implementation boundary

The first implementation should integrate with the university's approved
identity-card provider and WebAuthn. It should not accept client-submitted card
numbers, uploaded ID images, or a boolean such as `face_verified` as proof of
identity. Hardware/provider integration and enrollment should be implemented in
a follow-up change once the provider contract and security review are
available.
