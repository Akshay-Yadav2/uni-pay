Feature: Merchant Checkout Terminal
  As a merchant
  I want to scan a student's redemption token
  So that I can validate their purchase quickly and securely

  Background:
    Given the following NYU Pay users exist:
      | name          | email         | role     | balance |
      | Maya Student  | maya@nyu.edu  | student  | 200     |
      | Casey Cashier | casey@nyu.edu | merchant | 0       |
    And the NYU Pay users all belong to the campus "NYU Tandon"
    And "casey@nyu.edu" is staff at the merchant "Tandon Cafe"
    And I am logged in to NYU Pay as "casey@nyu.edu"

  Scenario: Merchant successfully scans a valid token
    Given "maya@nyu.edu" holds an unused redemption token "VALID123" worth 50 credits
    When I open the checkout terminal
    And I fill in "Token Code" with "VALID123"
    And I press "Process Token"
    Then I should see "Token successfully redeemed."
    And the NYU Pay balance of "maya@nyu.edu" should be 150 credits

  Scenario: A successfully scanned token is finalized automatically
    Given "maya@nyu.edu" holds an unused redemption token "VALID123" worth 50 credits
    When I open the checkout terminal
    And I fill in "Token Code" with "VALID123"
    And I press "Process Token"
    Then the redemption token "VALID123" should be marked as redeemed
    And the redemption token "VALID123" should have been redeemed at "Tandon Cafe"
