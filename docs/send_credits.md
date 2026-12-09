# Send Credits

## User Story 1: Basic send
As a student,
I want to send credits to another Uni Pay user,
so that I can pay someone back.

Acceptance criteria:
1. When a VIP student with 200 credits sends 50 credits to another Uni Pay user, the sender's balance becomes 150 credits and the recipient's balance goes up by 50.
2. When a Free student with 100 credits sends 50 credits to another Uni Pay user, a 1 credit platform fee (2% of 50) is charged on top, so the sender's balance becomes 49 credits and the recipient receives the full 50.
3. After a student sends 50 credits to Abhigam, the page shows "Sent 50 credits to Abhigam".
4. After a send, a transaction record exists with the sender, the recipient and the amount of 50 credits.

## User Story 2: VIP daily limit
As a VIP student,
I want to send more than the Free tier's daily limit of 50 credits,
so that I can pay my share when splitting a large cost.

Acceptance criteria:
1. A VIP student with 600 credits can send 100 credits to another Uni Pay user in one transfer, which is more than the Free tier limit of 50.
2. A VIP student who has already sent 450 credits today cannot send another 100, because the day's total would be 550, over the 500 limit. The student sees a daily-limit message and neither balance changes.
3. A VIP student who has sent 450 credits today can send 50 more, bringing the day's total to exactly 500, and the transfer succeeds.
4. A VIP student who sent 500 credits yesterday can send 500 credits today, and the transfer succeeds (the day resets at midnight campus time).

## User Story 3: Free daily limit
As a Free student,
I want to see a clear warning when a transfer goes over my daily limit of 50 credits,
so that I can still pay the person I owe by sending less or upgrading to VIP.

Acceptance criteria:
1. A Free student who has already sent 40 credits today cannot send another 20, because the total would be 60, over the 50 limit. The student sees a daily-limit warning, and neither balance changes.
2. A Free student with 120 credits sends 50 credits, pays a 1 credit fee (2% of 50), and ends with 69 credits, which uses up the full 50 credit daily limit.
3. A Free student who has sent exactly 50 credits today cannot send 1 more credit, sees a daily-limit warning, and neither balance changes.

## Out of scope
- Friend requests: any Uni Pay user can receive credits.
- PayDrop proximity transfers (a separate feature).
- Rounding rules for fees on amounts that are not multiples of 50.

## MVC outline
- **Models:** a Transfer with a sender and a recipient (both Users), an amount, a fee, a channel ("standard" here, "paydrop" for PayDrop), a status and a timestamp. A User has a name, an NYU email, a role and a tier (free or vip), and has one Wallet that holds the balance. The day's total is the sum of the sender's completed Transfers since midnight campus time.
- **Views:** a `transfers/new` page with a "Search Uni Pay users" field, a recipient results list, an "Amount" field and a "Send credits" button. After sending, a flash message confirms the send ("Sent 50 credits to Abhigam") or shows the daily-limit warning ("Daily transfer limit of 50 credits reached").
- **Controllers:** a TransfersController with new (show the form), create (check the daily limit and balance, move the credits between Wallets, record the Transfer) and a search action for recipients. The same create logic backs POST /api/v1/transactions from the REST API spec.
