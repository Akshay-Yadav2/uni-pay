@wip
Feature: View wallet balance
  As a student
  I want to see my credit balance, recent activity and daily transfer allowance
  So that I know what I can spend or send

  # Happy path
  Scenario: Signed-in student sees their current balance
    Given I am signed in as a "free" tier student with 1250 credits
    When I visit my wallet page
    Then the wallet should show "My Wallet"
    And the wallet should show "1,250 credits"

  # Happy path
  Scenario: Student sees their most recent transactions, newest first
    Given I am signed in as a "free" tier student with 70 credits
    And my wallet has the following transactions:
      | description                | amount | days_ago |
      | Event: HackNYU check-in    | 50     | 3        |
      | Marketplace: NYU hoodie    | -20    | 2        |
      | Event: Career fair check-in | 40    | 1        |
    When I visit my wallet page
    Then I should see 3 recent transactions
    And the first recent transaction should be "Event: Career fair check-in"
    And the wallet should show "-20"

  # Happy path
  Scenario: VIP student sees their tier and daily transfer limit
    Given I am signed in as a "vip" tier student with 900 credits
    When I visit my wallet page
    Then the wallet should show "VIP"
    And the wallet should show "Daily transfer limit: 500 credits"

  # Sad path
  Scenario: Visitor who is not signed in cannot see a wallet
    Given I am not signed in
    When I visit my wallet page
    Then I should be on the sign in page
    And I should see the alert "Please sign in to view your wallet."

  # Edge case
  Scenario: Student with an empty wallet sees a zero balance and a hint
    Given I am signed in as a "free" tier student with 0 credits
    When I visit my wallet page
    Then the wallet should show "0 credits"
    And the wallet should show "You have no credits yet. Attend a campus event to earn some!"
    And the wallet should show "No transactions yet."

  # Edge case
  Scenario: Free student who already sent their daily limit
    Given I am signed in as a "free" tier student with 300 credits
    And I have already sent 50 credits today
    When I visit my wallet page
    Then the wallet should show "You have reached today's transfer limit."

  # Edge case
  Scenario: Student with more than 10 transactions only sees the latest 10
    Given I am signed in as a "free" tier student with 120 credits
    And my wallet has 12 transactions
    When I visit my wallet page
    Then I should see 10 recent transactions
    And I should see a "View full history" link
