
1. Design Document

User Story 1: As a merchant, I want to scan a student's redemption token so that I can quickly validate their purchase.

User Story 2: As a merchant, I want to see a clear error if a token is already used so that I do not accidentally accept duplicate tokens.

User Story 3: As a merchant, I want the system to automatically mark the token as redeemed upon a successful scan so that the transaction is finalized securely.

Acceptance Criteria:

(Happy Path) Given a valid, unused token string, when the merchant submits it, the system displays a "Success" message and updates the token status to redeemed.

(Sad Path) Given a token string that was previously redeemed, when the merchant submits it, the system displays a "Token already redeemed" error.

(Edge Case) Given an empty or malformed token string (e.g., special characters only), when submitted, the system displays an "Invalid QR format" error rather than crashing.


2. MVC Outline
   
Model: A Token model with code:string, is_redeemed:boolean, and user_id:integer attributes.

View: A checkout/scanner.html.erb view containing a text input (simulating the QR scanner input) and a submit button, plus a designated area for flash success/error messages.

Controller: A CheckoutController with new (to show the scanner) and process_token (to handle the submission logic and update the database) actions.
