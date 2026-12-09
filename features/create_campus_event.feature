Feature: Create Campus Event
  As an event organizer
  I want to create a campus event
  So that students know what is happening and can check in

  Background:
    Given the following Uni Pay users exist:
      | name             | email          | role      | balance |
      | Olivia Organizer | olivia@nyu.edu | organizer | 0       |
      | Maya Student     | maya@nyu.edu   | student   | 0       |
    And everyone in Uni Pay studies at the campus "NYU Tandon"

  Scenario: Organizer creates a new campus event with a title and date
    Given I am logged in to Uni Pay as "olivia@nyu.edu"
    When I open the new event page
    And I fill in "Title" with "Fall Festival"
    And I fill in "Event Date" with a date 7 days from now
    And I press "Create Event"
    Then I should see "Event created."
    And I should see "Fall Festival"

  Scenario: The new event page shows a QR code that leads to the check-in page
    Given I am logged in to Uni Pay as "olivia@nyu.edu"
    When I create an event titled "Fall Festival" that starts 7 days from now
    Then I should see the "Fall Festival" QR code
    And I should see the check-in link for "Fall Festival"

  Scenario: Every event gets its own unique QR code
    Given I am logged in to Uni Pay as "olivia@nyu.edu"
    When I create an event titled "Fall Festival" that starts 7 days from now
    And I create an event titled "Career Fair" that starts 9 days from now
    Then the events "Fall Festival" and "Career Fair" should have different check-in links

  Scenario: Organizer cannot create an event without a title
    Given I am logged in to Uni Pay as "olivia@nyu.edu"
    When I open the new event page
    And I fill in "Event Date" with a date 7 days from now
    And I press "Create Event"
    Then I should see "Title can't be blank"
    And no event should have been created

  Scenario: Organizer cannot create an event in the past
    Given I am logged in to Uni Pay as "olivia@nyu.edu"
    When I open the new event page
    And I fill in "Title" with "Yesterday's Party"
    And I fill in "Event Date" with a date 3 days ago
    And I press "Create Event"
    Then I should see "Event date must be in the future"
    And no event should have been created

  Scenario: Organizer cannot create an event without a date
    Given I am logged in to Uni Pay as "olivia@nyu.edu"
    When I open the new event page
    And I fill in "Title" with "Mystery Night"
    And I press "Create Event"
    Then I should see "Event date can't be blank"
    And I should not see "Checkin closes at"
    And no event should have been created

  Scenario: A student cannot create events
    Given I am logged in to Uni Pay as "maya@nyu.edu"
    When I open the new event page
    Then I should see "You are not authorized to access this page"
    And no event should have been created
