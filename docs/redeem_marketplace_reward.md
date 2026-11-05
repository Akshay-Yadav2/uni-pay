# Redeem a Marketplace Reward

**Feature owner:** Vansh Mehta

## Feature description
This feature allows a registered user to redeem an available marketplace reward using credits in their account. The application should verify the user's balance and the reward's availability before completing a redemption.

## User stories and acceptance criteria

### User story 1: Redeem a reward with enough credits
As a registered user, I want to redeem a reward when I have enough credits so that I can receive an item or benefit from the marketplace.

Acceptance criteria:
1. The reward's name and credit cost are visible in the marketplace.
2. The user's available credit balance is visible before redemption.
3. A user with enough credits can redeem an available reward.
4. The user's balance is reduced by the reward cost exactly once.
5. The user sees a confirmation after a successful redemption.

### User story 2: Prevent redemption when the balance is too low
As a registered user, I want the application to reject a redemption when I do not have enough credits so that I cannot spend credits I do not own.

Acceptance criteria:
1. A user with fewer credits than the reward cost cannot complete the redemption.
2. A clear insufficient-credits message is shown.
3. The failed attempt does not change the user's balance.
4. The user can return to the marketplace and select another reward.

### User story 3: Handle an unavailable reward
As a registered user, I want to know when a reward is unavailable so that I do not expect to redeem something that cannot be provided.

Acceptance criteria:
1. Unavailable rewards are marked as unavailable or cannot be selected.
2. An attempt to redeem an unavailable reward is rejected.
3. No credits are deducted for a failed attempt.
4. The user sees a message explaining that the reward is unavailable.

## Scenarios to test
- **Happy path:** A user with sufficient credits redeems an available reward and receives a confirmation.
- **Sad path:** A user with insufficient credits tries to redeem a reward; the application shows an error and preserves the balance.
- **Edge case:** A reward becomes unavailable before redemption; the application rejects the attempt and preserves the balance.

## Anticipated MVC components

- **Models:** `User` (credit balance); `Listing` or a dedicated `MarketplaceReward` (name, credit cost, availability); `Transaction` or `Redemption` (user, reward/listing, credits spent, timestamp, status). Use the actual model names already present in the project where possible.
- **Views:** Marketplace/reward listing page showing the reward, cost, user's balance, redemption action, and success/error feedback.
- **Controllers:** A controller action to show available rewards and a redemption/create action that validates availability and credit balance before recording the transaction and deducting credits.

## Out of scope
Payment processing and purchasing additional credits are not part of this feature.
