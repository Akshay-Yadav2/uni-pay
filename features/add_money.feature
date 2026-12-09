Feature: Add money
  As an Uni Pay student
  I want to add money to my wallet with a card
  So that I can buy credits without waiting for a campus event

  Background:
    Given the following Uni Pay users exist:
      | name       | email          | role    | tier | balance |
      | Fiona Free | ff1000@nyu.edu | student | free | 85      |
    And I am logged in to Uni Pay as "ff1000@nyu.edu"
    And card payments are set up

  # ---------- Story 1: Pick an amount ----------

  Scenario: Student opens Add money from the home page
    When I go to the home page
    And I follow "Add money"
    Then I should see "Current balance"
    And I should see "85 credits"
    And I should see "$1 = 10 credits"

  Scenario: Student opens Add money from the wallet
    When I visit my wallet page
    And I follow "Add money"
    Then I should see "Choose an amount"

  Scenario: Student picks a preset amount and is sent to Stripe
    When I add $20 to my wallet
    Then I should be sent to Stripe Checkout for $20.00

  Scenario: Student types their own amount
    When I add a custom $7 to my wallet
    Then I should be sent to Stripe Checkout for $7.00

  Scenario: Student types an amount over the limit
    When I add a custom $80 to my wallet
    Then I should see "Enter a whole-dollar amount from $1 to $50."

  # ---------- Story 2: Credits land in the wallet ----------

  Scenario: Credits are added once Stripe confirms the payment
    When I add $10 to my wallet
    And Stripe confirms the $10 top-up from "ff1000@nyu.edu"
    Then I should see "Added 100 credits to your wallet."
    And the Uni Pay balance of "ff1000@nyu.edu" should be 185 credits
    And the latest wallet entry for "ff1000@nyu.edu" should be "Added money by card ($10)" for 100 credits

  Scenario: Reloading the success page does not add the credits twice
    When I add $10 to my wallet
    And Stripe confirms the $10 top-up from "ff1000@nyu.edu"
    And I come back from Stripe again
    Then the Uni Pay balance of "ff1000@nyu.edu" should be 185 credits

  Scenario: Money added by card counts as received in the history
    When I add $5 to my wallet
    And Stripe confirms the $5 top-up from "ff1000@nyu.edu"
    And I visit my transaction history page
    And I filter the history by "Received"
    Then I should see "Added money by card ($5)"

  Scenario: Student who backs out of Stripe is not charged
    When I add $10 to my wallet
    And I back out of the Add money checkout
    Then I should see "Payment canceled. You weren't charged."
    And the Uni Pay balance of "ff1000@nyu.edu" should be 85 credits
