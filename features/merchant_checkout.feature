@wip
Feature: Merchant Checkout Terminal
  As a merchant
  I want to process redemption tokens
  So that I can validate student purchases securely

  Scenario: Merchant successfully scans a valid token
    Given I am a signed-in merchant on the checkout page
    And there is a valid, unused token with the code "VALID123"
    When I fill in "Token Code" with "VALID123"
    And I press "Process Token"
    Then I should see a message "Token successfully redeemed."

  Scenario: Merchant attempts to scan an already used token
    Given I am a signed-in merchant on the checkout page
    And there is a used token with the code "USED456"
    When I fill in "Token Code" with "USED456"
    And I press "Process Token"
    Then I should see an error message "Token already redeemed."
