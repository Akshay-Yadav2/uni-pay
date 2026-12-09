
Feature: Redeem a marketplace reward
  As a registered user
  I want to redeem an available marketplace reward using my credits
  So that I can receive a reward without spending more credits than I own

  Background:
    Given I am signed in as a registered user

  Scenario: Successfully redeem an available reward with enough credits
    Given my credit balance is 100
    And an available reward named "Wireless Mouse" costs 60 credits
    When I redeem the reward "Wireless Mouse"
    Then the reward redemption should be confirmed
    And my credit balance should be 40

  @javascript
  Scenario: See a confirmation popup and view the QR code after redeeming
    Given my credit balance is 100
    And an available reward named "Wireless Mouse" costs 60 credits
    When I redeem the reward "Wireless Mouse"
    Then I should see a popup saying "You have redeemed Wireless Mouse"
    And the QR code should be hidden
    When I click "View QR" in the popup
    Then I should see the QR code for my reward
    When I click "Close" in the popup
    Then the popup should be closed

  Scenario: Find a redeemed reward and its QR code again later
    Given my credit balance is 100
    And an available reward named "Wireless Mouse" costs 60 credits
    When I redeem the reward "Wireless Mouse"
    Then the reward "Wireless Mouse" should be marked as redeemed with its QR code
    When I open my receipts
    Then my receipts should list "Wireless Mouse" for 60 credits with its QR code

  Scenario: Get a confirmation email with a QR code after redeeming
    Given my credit balance is 100
    And an available reward named "Wireless Mouse" costs 60 credits
    When I redeem the reward "Wireless Mouse"
    Then a redemption confirmation email for "Wireless Mouse" should be sent to my email address
    And that email should show a QR code for my reward
    When I open the reward pass link in that email
    Then I should see a valid reward pass for "Wireless Mouse"

  Scenario: Reject redemption when the user has insufficient credits
    Given my credit balance is 20
    And an available reward named "Wireless Mouse" costs 60 credits
    When I try to redeem the reward "Wireless Mouse"
    Then I should see an insufficient credits message
    And my credit balance should remain 20

  Scenario: Reject redemption when the reward is unavailable
    Given my credit balance is 100
    And a reward named "Wireless Mouse" costs 60 credits is unavailable
    When I try to redeem the reward "Wireless Mouse"
    Then I should see a reward unavailable message
    And my credit balance should remain 100

  Scenario: Prevent a duplicate redemption from deducting credits twice
    Given my credit balance is 100
    And an available reward named "Wireless Mouse" costs 60 credits
    When I redeem the reward "Wireless Mouse" once
    And I submit the same redemption again
    Then the reward should not be redeemed twice
    And my credit balance should be 40
