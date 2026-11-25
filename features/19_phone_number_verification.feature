Feature: Verify a phone number
  As a student
  I want to confirm my phone number with a code texted to it
  So that I can send transfers large enough to need SMS verification

  Background:
    Given a tenant "NYU Tandon" with an SMS verification threshold of 300 credits
    And I am a signed-in student without a verified phone number

  # Happy path
  Scenario: Student verifies a phone number with the texted code
    Given I am on my profile page
    When I follow "Verify a phone number"
    And I fill in "Phone number" with "(929) 555-0100"
    And I press "Send code"
    Then I should see "Code sent to ***-***-0100"
    And 1 SMS should have been sent to "+19295550100"
    When I fill in "Verification code" with the code from the SMS
    And I press "Verify"
    Then I should see "Phone number verified."
    And my phone number should be verified as "+19295550100"

  # Sad path
  Scenario: A wrong code leaves the phone number unverified
    Given I have asked for a code for "9295550100"
    When I fill in "Verification code" with "000000"
    And I press "Verify"
    Then I should see "That code is not correct."
    And my phone number should not be verified

  # Sad path
  Scenario: A number that is not a US phone number is refused before any SMS
    Given I am on the phone verification page
    When I fill in "Phone number" with "12345"
    And I press "Send code"
    Then I should see "Enter a 10-digit US phone number."
    And no SMS should have been sent

  # Edge case
  Scenario: Asking for another code within a minute is refused
    Given I have asked for a code for "9295550100"
    And I am on the phone verification page
    When I fill in "Phone number" with "9295550100"
    And I press "Send code"
    Then I should see "Please wait a minute before asking for another code."
    And 1 SMS should have been sent to "+19295550100"
