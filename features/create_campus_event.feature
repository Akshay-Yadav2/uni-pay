Feature: Create Campus Event
  As an event organizer
  I want to create a campus event
  So that students know what is happening and can check in

  Background:
    Given the following NYU Pay users exist:
      | name             | email          | role      | balance |
      | Olivia Organizer | olivia@nyu.edu | organizer | 0       |
      | Maya Student     | maya@nyu.edu   | student   | 0       |
    And the NYU Pay users all belong to the campus "NYU Tandon"

  Scenario: Organizer creates a new campus event with a title and date
    Given I am logged in to NYU Pay as "olivia@nyu.edu"
    When I open the new event page
    And I fill in "Title" with "Fall Festival"
    And I fill in "Event Date" with a date 7 days from now
    And I press "Create Event"
    Then I should see "Event created."
    And I should see "Fall Festival"
