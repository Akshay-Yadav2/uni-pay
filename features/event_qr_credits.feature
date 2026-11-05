Feature: Scan an event QR code to earn credits
  As a student
  I want to scan a campus event's QR code and claim credits
  So that I am rewarded for attending campus events

  Background:
    Given a campus event "HackNYU" worth 25 credits with check-in open

  # Happy path
  Scenario: Student claims credits for an event
    Given I am signed in as a "free" tier student with 100 credits
    When I scan the QR code for "HackNYU"
    Then I should see "HackNYU"
    And I should see "Worth 25 credits"
    When I press "Claim credits"
    Then I should see "You earned 25 credits for HackNYU!"
    And my wallet balance should be 125 credits
    And my wallet should have a ledger entry "Event: HackNYU check-in" for 25 credits

  # Sad path
  Scenario: Student scans a QR code that does not exist
    Given I am signed in as a "free" tier student with 100 credits
    When I scan a QR code with the code "not-a-real-code"
    Then I should see "This QR code is not valid."
    And my wallet balance should be 100 credits

  # Sad path
  Scenario: Visitor who is not signed in is sent to log in
    Given I am not signed in
    When I scan the QR code for "HackNYU"
    Then I should be on the sign in page
    And I should see the alert "Please sign in to claim event credits."

  # Edge case
  Scenario: Student cannot claim the same event twice
    Given I am signed in as a "free" tier student with 100 credits
    And I have already checked in to "HackNYU"
    When I scan the QR code for "HackNYU"
    Then I should see "You already checked in to HackNYU."
    And I should not see "Claim credits"
    And my wallet balance should be 100 credits

  # Edge case
  Scenario: Check-in has closed for the event
    Given a campus event "Career Fair" worth 40 credits whose check-in has closed
    And I am signed in as a "free" tier student with 100 credits
    When I scan the QR code for "Career Fair"
    Then I should see "Check-in for Career Fair is closed."
    And I should not see "Claim credits"
    And my wallet balance should be 100 credits
