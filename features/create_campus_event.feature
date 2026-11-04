@wip
Feature: Create Campus Event
  As an event organizer
  I want to create an event that generates a QR code
  So that students can check into my event

  Scenario: Organizer successfully creates a future event
    Given I am a signed-in event organizer
    And I am on the new event page
    When I fill in "Title" with "Fall Festival"
    And I fill in "Event Date" with "2026-11-15"
    And I press "Create Event"
    Then I should be on the event show page
    And I should see the "Fall Festival" QR code

  Scenario: Organizer fails to create an event without a title
    Given I am a signed-in event organizer
    And I am on the new event page
    When I fill in "Event Date" with "2026-11-15"
    And I press "Create Event"
    Then I should see an error message "Title can't be blank"
