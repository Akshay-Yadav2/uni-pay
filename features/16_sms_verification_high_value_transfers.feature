Feature: SMS verification for high-value transfers
  As a student sending a large amount of credits
  I want to confirm the transfer with a code texted to my phone
  So that nobody else can drain my wallet

  Background:
    Given a tenant "NYU Tandon" with an SMS verification threshold of 300 credits
    And I am a signed-in VIP student with 2000 credits and a verified phone number
    And a student "Hena Patel" exists in my tenant

  # Happy path
  Scenario: Sender confirms a high-value transfer with the correct code
    Given I am on the new transfer page
    When I fill in "Recipient" with "Hena Patel"
    And I fill in "Amount" with "400"
    And I press "Send Credits"
    Then I should see "Code sent to ***-***-1234"
    And 1 SMS should have been sent to my phone number
    When I fill in "Verification code" with the code from the SMS
    And I press "Verify"
    Then I should see "Transfer completed"
    And my balance should be 1600 credits
    And "Hena Patel" should have 400 credits

  Scenario: A transfer below the threshold posts without verification
    Given I am on the new transfer page
    When I fill in "Recipient" with "Hena Patel"
    And I fill in "Amount" with "120"
    And I press "Send Credits"
    Then I should see "Transfer completed"
    And no SMS should have been sent
    And my balance should be 1880 credits

  # Sad path
  Scenario: Sender enters the wrong code
    Given I have a transfer of 750 credits to "Hena Patel" awaiting SMS verification
    And I am on the SMS verification page for that transfer
    When I fill in "Verification code" with "000000"
    And I press "Verify"
    Then I should see "That code is not correct."
    And the transfer should still be "pending_verification"
    And my balance should be 2000 credits

  Scenario: Verification locks after three failed attempts
    Given I have a transfer of 750 credits to "Hena Patel" awaiting SMS verification
    And I am on the SMS verification page for that transfer
    When I submit an incorrect verification code 3 times
    Then I should see "This transfer has been cancelled for your security."
    And the transfer should still be "cancelled"
    And my balance should be 2000 credits

  # Edge cases
  Scenario: The code has expired
    Given I have a transfer of 750 credits to "Hena Patel" awaiting SMS verification
    And the verification code was sent 11 minutes ago
    And I am on the SMS verification page for that transfer
    When I fill in "Verification code" with the code from the SMS
    And I press "Verify"
    Then I should see "That code has expired."
    And I should see a "Resend code" button
    And the transfer should still be "pending_verification"

  Scenario: Twilio is unavailable when the code is requested
    Given the Twilio API is returning an error
    And I am on the new transfer page
    When I fill in "Recipient" with "Hena Patel"
    And I fill in "Amount" with "400"
    And I press "Send Credits"
    Then I should see "We could not send your verification code. Please try again."
    And the transfer should still be "pending_verification"
    And my balance should be 2000 credits

  Scenario: A transfer exactly at the threshold still requires verification
    Given I am on the new transfer page
    When I fill in "Recipient" with "Hena Patel"
    And I fill in "Amount" with "300"
    And I press "Send Credits"
    Then I should see "Code sent to ***-***-1234"
    And 1 SMS should have been sent to my phone number

  Scenario: Sender has no verified phone number
    Given my phone number is not verified
    And I am on the new transfer page
    When I fill in "Recipient" with "Hena Patel"
    And I fill in "Amount" with "400"
    And I press "Send Credits"
    Then I should be on the phone verification page
    And I should see "Verify a phone number before sending large transfers."
    And no SMS should have been sent

  # Story 3, criterion 4
  Scenario: Sender asks for a new code
    Given I have a transfer of 400 credits to "Hena Patel" awaiting SMS verification
    And the last code was sent 2 minutes ago
    And I am on the SMS verification page for that transfer
    When I press "Resend code"
    Then I should see "A new code was sent to ***-***-1234"
    And 2 SMS should have been sent to my phone number
    When I fill in "Verification code" with the code from the SMS
    And I press "Verify"
    Then I should see "Transfer completed"

  Scenario: Asking for a new code within a minute is refused
    Given I have a transfer of 400 credits to "Hena Patel" awaiting SMS verification
    And I am on the SMS verification page for that transfer
    When I press "Resend code"
    Then I should see "Please wait a minute before asking for another code."
    And 1 SMS should have been sent to my phone number
