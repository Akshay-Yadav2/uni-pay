@javascript
Feature: PayDrop finds friends nearby by sharing location
  As an Uni Pay student with PayDrop open
  I want my phone to share where I am
  So that a VIP friend standing next to me can find me and send me credits

  Background:
    Given the following Uni Pay users exist:
      | name         | email          | role    | tier | balance |
      | Akshay Yadav | ay3417@nyu.edu | student | vip  | 200     |
      | Maya Rao     | mr1234@nyu.edu | student | free | 50      |

  # Happy path
  Scenario: Two students with PayDrop open find each other and complete a PayDrop
    Given "mr1234@nyu.edu" has PayDrop open on their phone
    And "ay3417@nyu.edu" has PayDrop open on their phone 5 meters away
    Then "ay3417@nyu.edu" should see "Maya Rao" in their PayDrop nearby list
    When "ay3417@nyu.edu" sends 25 credits to "Maya Rao" with PayDrop
    Then "mr1234@nyu.edu" should see a PayDrop code on their phone without reloading
    When "ay3417@nyu.edu" confirms the PayDrop with that code
    Then "ay3417@nyu.edu" should see "Sent 25 credits to Maya Rao" on their phone
    And "mr1234@nyu.edu" should see "Payment received" on their phone
    And "mr1234@nyu.edu" should see "You received 25 credits from Akshay Yadav" on their phone
    And "mr1234@nyu.edu" should be taken to their dashboard
    And the Uni Pay balance of "mr1234@nyu.edu" should be 75 credits

  # Sad path
  Scenario: A student across the street is not listed
    Given "mr1234@nyu.edu" has PayDrop open on their phone
    And "ay3417@nyu.edu" has PayDrop open on their phone 80 meters away
    Then "ay3417@nyu.edu" should not see "Maya Rao" in their PayDrop nearby list

  # Sad path
  Scenario: A student who blocks location still sees the payment arrive
    Given "ay3417@nyu.edu" has started a PayDrop of 25 credits to "mr1234@nyu.edu"
    And "mr1234@nyu.edu" has PayDrop open on their phone with location blocked
    Then "mr1234@nyu.edu" should see a PayDrop code on their phone without reloading
    When the PayDrop to "mr1234@nyu.edu" is confirmed
    Then "mr1234@nyu.edu" should see "Payment received" on their phone
    And "mr1234@nyu.edu" should be taken to their dashboard

  # Sad path
  Scenario: A student who blocks location is told how to turn it on
    Given "ay3417@nyu.edu" has PayDrop open on their phone with location blocked
    Then "ay3417@nyu.edu" should see "Location is blocked for Uni Pay" on their phone
