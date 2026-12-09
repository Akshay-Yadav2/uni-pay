
1.1 Purpose
Uni Pay is a campus-wide credit issuance, marketplace, and peer-to-peer (P2P) reward system. The application incentivizes active university participation—such as attending student organization events, submitting academic coursework on time, joining campus clubs, and placing in hackathons—by rewarding students with digital campus credits. These credits can subsequently be redeemed across NYU dining halls, university bookstores, swag shops, or applied toward administrative costs such as health insurance fee waivers.

1.2 Target Users
Students: Earn credits through campus involvement, spend credits on university rewards, and execute real-time P2P credit transfers using proximity-based matchmaking.

Event Organizers & Campus Merchants: Create events, issue dynamic attendance verification tokens, manage vendor inventory, and collect credit payments for swag or services.

Platform Administrators: Manage global platform configurations, audit double-entry ledger logs, resolve user transaction disputes, and maintain system health.

1.3 Scope & Technical Architecture Context
Uni Pay is built as a multi-tenant Software-as-a-Service (SaaS) application. It enforces strict data isolation across distinct NYU schools and campuses (e.g., NYU Tandon, NYU CAS, NYU Stern, NYU Abu Dhabi).

The platform leverages a Ruby on Rails backend providing both an administrative HTML interface and a documented RESTful JSON API. A double-entry accounting ledger guarantees transaction integrity, while real-time WebSockets powered by ActionCable drive Uni PayDrop—a proximity discovery protocol with SMS two-factor authentication (Twilio API) for instant peer-to-peer credit transfers.
