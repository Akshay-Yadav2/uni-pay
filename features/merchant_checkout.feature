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

  Scenario: Merchant attempts to scan an already redeemed token
    Given "maya@nyu.edu" holds a redeemed redemption token "USED456" worth 50 credits
    When I open the checkout terminal
    And I fill in "Token Code" with "USED456"
    And I press "Process Token"
    Then I should see "Token already redeemed."
    And the NYU Pay balance of "maya@nyu.edu" should be 200 credits

  Scenario: Merchant submits a malformed token
    When I open the checkout terminal
    And I fill in "Token Code" with "!!!###"
    And I press "Process Token"
    Then I should see "Invalid QR format."

  Scenario: Merchant submits a token that does not exist
    When I open the checkout terminal
    And I fill in "Token Code" with "NOSUCH999"
    And I press "Process Token"
    Then I should see "Token not found."

  Scenario: The student cannot cover the token
    Given "maya@nyu.edu" holds an unused redemption token "BIGSPEND1" worth 500 credits
    When I open the checkout terminal
    And I fill in "Token Code" with "BIGSPEND1"
    And I press "Process Token"
    Then I should see "Student does not have enough credits."
    And the redemption token "BIGSPEND1" should still be unused
    And the NYU Pay balance of "maya@nyu.edu" should be 200 credits
