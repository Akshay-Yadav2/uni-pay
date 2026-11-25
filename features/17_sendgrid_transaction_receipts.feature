Feature: Email receipts for transactions
  As a student who just spent credits
  I want an emailed receipt for the transaction
  So that I have a record of it outside the application

  Background:
    Given a tenant "NYU Tandon" in the "America/New_York" time zone
    And I am a signed-in student with 800 credits and a confirmed email address
    And a merchant "Tandon Cafe" exists in my tenant

  # Happy path
  Scenario: A receipt is emailed after a redemption
    Given I am on the wallet page
    When I redeem 50 credits at "Tandon Cafe"
    Then 1 receipt email should have been sent to my email address
    And the receipt subject should be "Receipt for your redemption of 50 credits"
    And the receipt should show the counterparty "Tandon Cafe"
    And the receipt should show the transaction reference
    And the receipt should be marked "sent"

  Scenario: Re-sending a receipt from the history page
    Given I have a completed redemption of 50 credits at "Tandon Cafe"
    And I am on the receipts page
    When I press "Email receipt"
    Then I should see "Receipt sent to rs10248@nyu.edu"
    And 1 receipt email should have been sent to my email address

  # Sad path
  Scenario: SendGrid rejects the receipt but the transaction stands
    Given the SendGrid API is returning a 502 error
    And I am on the wallet page
    When I redeem 50 credits at "Tandon Cafe"
    Then the transaction should still be "completed"
    And my wallet balance should be 750 credits
    And the receipt should be marked "failed"
    And the receipt error should mention "502"

  Scenario: A student cannot email a receipt for someone else's transaction
    Given another student has a completed redemption of 20 credits at "Tandon Cafe"
    When I request a receipt for that transaction
    Then I should see a "not found" error
    And no receipt email should have been sent

  # Edge cases
  Scenario: Re-sending is capped at five times per day
    Given I have a completed redemption of 50 credits at "Tandon Cafe"
    And I have already re-sent that receipt 5 times today
    And I am on the receipts page
    When I press "Email receipt"
    Then I should see "You have re-sent this receipt too many times today."
    And no receipt email should have been sent

  Scenario: No receipt is sent to an unconfirmed email address
    Given my email address is not confirmed
    And I am on the wallet page
    When I redeem 50 credits at "Tandon Cafe"
    Then the transaction should still be "completed"
    And no receipt email should have been sent

  Scenario: A failed receipt still shows in the history with a marker
    Given I have a completed redemption of 50 credits at "Tandon Cafe" whose receipt failed
    And I am on the receipts page
    Then I should see "Receipt not sent"
    And I should see "50"

  # Receipts only go to a confirmed address, so a student needs a way to confirm it
  Scenario: Student confirms their email from the emailed link
    Given my email address is not confirmed
    And I am on the receipts page
    Then I should see "Confirm your email address to get receipts."
    When I press "Send confirmation email"
    Then I should see "Confirmation email sent to rs10248@nyu.edu"
    And a confirmation email should have been sent to my email address
    When I follow the confirmation link in that email
    Then I should see "Email confirmed. Receipts will now be emailed to you."
    And my email address should be confirmed

  Scenario: An old or tampered confirmation link does nothing
    Given my email address is not confirmed
    When I visit a confirmation link with the token "not-a-real-token"
    Then I should see "That confirmation link is invalid or has expired."
    And my email address should not be confirmed
