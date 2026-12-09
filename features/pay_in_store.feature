Feature: Pay in store
  As an NYU student
  I want to get a one-time code for an amount of credits
  So that I can pay at a campus shop by showing the code to the cashier

  Background:
    Given the following Uni Pay users exist:
      | name          | email         | role     | balance |
      | Maya Student  | maya@nyu.edu  | student  | 100     |
      | Casey Cashier | casey@nyu.edu | merchant | 0       |
    And the Uni Pay users all belong to the campus "NYU Tandon"
    And "casey@nyu.edu" is staff at the merchant "Tandon Cafe"

  # Happy path
  Scenario: A student pays at the campus cafe with a Pay in store code
    Given I am logged in to Uni Pay as "maya@nyu.edu"
    When I get a Pay in store code for 20 credits
    Then I should see "Show this to the cashier"
    When "casey@nyu.edu" enters my Pay in store code at the checkout terminal
    Then the cashier should see "Token successfully redeemed. 20 credits from Maya Student."
    And the cashier should see "Maya Student" in today's payments
    And the Uni Pay balance of "maya@nyu.edu" should be 80 credits
    And the Uni Pay balance of "casey@nyu.edu" should be 20 credits
    When I visit the Pay in store page
    Then I should see "Paid 20 credits to Tandon Cafe"

  # Sad path
  Scenario: A student asks for more credits than they have
    Given I am logged in to Uni Pay as "maya@nyu.edu"
    When I get a Pay in store code for 500 credits
    Then I should see "You only have 100 credits"

  # Sad path
  Scenario: The cashier enters a code that has expired
    Given I am logged in to Uni Pay as "maya@nyu.edu"
    And I get a Pay in store code for 20 credits
    When 11 minutes pass
    And "casey@nyu.edu" enters my Pay in store code at the checkout terminal
    Then the cashier should see "This code has expired. Ask the student for a new one."
    And the Uni Pay balance of "maya@nyu.edu" should be 100 credits

  # Sad path
  Scenario: The cashier leaves the code box empty
    Given I am logged in to Uni Pay as "casey@nyu.edu"
    When I open the checkout terminal
    And I press "Process Token"
    Then I should see "Enter a token code."
