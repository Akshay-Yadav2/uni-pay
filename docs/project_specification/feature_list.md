# 4.0 Comprehensive Feature List

Following table details the primary functional capabilities of the NYU Pay platform:

| Feature Name | Target User Role | Description | Tier Availability |
|---|---|---|---|
| Event Attendance Credit Minting | Organizer, Admin | Generates dynamic, time-bound QR codes for campus events. Scanning the QR code verifies student presence and mints credits into their account. | Available on All Tiers |
| NYU PayDrop (P2P Transfers) | Student User | Proximity-based, peer-to-peer credit transfer system using real-time WebSockets and OTP verification. | Free: Up to $50/day; Pro: Up to $500/day |
| Campus Marketplace Catalog | Student User | E-commerce portal allowing students to spend accumulated credits on meal plan top-ups, NYU swag, and gift cards. | Free: Basic Catalog; Pro: Full VIP Catalog |
| Insurance Fee Waiver Claims | Student User | High-value credit redemption portal where students convert earned credits into an administrative fee waiver voucher. | Pro Tier Only |
| Merchant Checkout Terminal | Merchant | Digital point-of-sale interface for campus vendors to scan student redemption barcodes and collect credit payments. | Available on All Tiers |
| Tenant Data Isolation | System Admin | Multi-tenant organization scoping that strictly segregates user balances, transactions, and catalogs across NYU campuses. | Enterprise / Admin |
| Twilio 2FA Transfer Protection | Student User | Triggers an automated SMS 2-Factor authentication payload for transfers exceeding security threshold limits. | Available on All Tiers |
| ID Card and Platform-Authenticator Sign-In | Student User | Optional passwordless sign-in that verifies an approved NYU ID-card scan and then requires Face ID, Windows Hello, or an equivalent WebAuthn platform authenticator. | Available on All Tiers |
| Google Sign-In | Student User | Lets eligible NYU users create or access an account through Google OAuth. | Available on All Tiers |
| Stripe VIP Card Upgrade | Student User | Sends a Free student to Stripe Checkout to upgrade to VIP for $1.99, then confirms the payment by webhook. | Free Tier Users |
| Auditing & Dispute Resolution | System Admin | Searchable ledger history console allowing administrators to inspect raw PaperTrail audit logs and resolve transfer disputes. | Admin Only |
