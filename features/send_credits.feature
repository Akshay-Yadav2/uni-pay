Feature: Send credits
  As a student
  I want to send credits to another NYU Pay user
  So that I can pay someone back

  Background:
    Given the following NYU Pay users exist:
      | name           | email           | role    | tier | balance |
      | Jayant Katiyar | jk7425@nyu.edu  | student | vip  | 600     |
      | Fiona Free     | ff1000@nyu.edu  | student | free | 120     |
      | Abhigam Shah   | as23662@nyu.edu | student | free | 50      |

  # ---------- Story 1: Basic send ----------

  Scenario: VIP student sends credits to another user
    Given I am logged in to NYU Pay as "jk7425@nyu.edu"
    And the NYU Pay balance of "jk7425@nyu.edu" is 200 credits
    When I visit the send credits page
    And I search for "Abhigam"
    And I choose "Abhigam Shah" from the search results
    And I fill in the amount with "50"
    And I press "Send Credits"
    Then I should see "Sent 50 credits to Abhigam"
    And the NYU Pay balance of "jk7425@nyu.edu" should be 150 credits
    And the NYU Pay balance of "as23662@nyu.edu" should be 100 credits

  Scenario: Free student pays a 2% platform fee on top of the amount
    Given I am logged in to NYU Pay as "ff1000@nyu.edu"
    And the NYU Pay balance of "ff1000@nyu.edu" is 100 credits
    When I send 50 credits to "Abhigam Shah"
    Then the NYU Pay balance of "ff1000@nyu.edu" should be 49 credits
    And the NYU Pay balance of "as23662@nyu.edu" should be 100 credits

  Scenario: Confirmation message names the amount and the recipient
    Given I am logged in to NYU Pay as "jk7425@nyu.edu"
    When I send 50 credits to "Abhigam Shah"
    Then I should see "Sent 50 credits to Abhigam"

  Scenario: A transaction record is created after a send
    Given I am logged in to NYU Pay as "jk7425@nyu.edu"
    When I send 50 credits to "Abhigam Shah"
    Then a transaction should exist from "jk7425@nyu.edu" to "as23662@nyu.edu" for 50 credits

  # ---------- Story 2: VIP daily limit ----------

  Scenario: VIP student can send more than the Free tier limit in one transfer
    Given I am logged in to NYU Pay as "jk7425@nyu.edu"
    When I send 100 credits to "Abhigam Shah"
    Then I should see "Sent 100 credits to Abhigam"
    And the NYU Pay balance of "jk7425@nyu.edu" should be 500 credits
    And the NYU Pay balance of "as23662@nyu.edu" should be 150 credits

  Scenario: VIP send that would pass the 500 credit daily limit is rejected
    Given I am logged in to NYU Pay as "jk7425@nyu.edu"
    And "jk7425@nyu.edu" has already sent 450 credits today
    When I send 100 credits to "Abhigam Shah"
    Then I should see "Daily transfer limit of 500 credits reached"
    And the NYU Pay balance of "jk7425@nyu.edu" should be 600 credits
    And the NYU Pay balance of "as23662@nyu.edu" should be 50 credits

  Scenario: VIP send that brings the daily total to exactly 500 succeeds
    Given I am logged in to NYU Pay as "jk7425@nyu.edu"
    And "jk7425@nyu.edu" has already sent 450 credits today
    When I send 50 credits to "Abhigam Shah"
    Then I should see "Sent 50 credits to Abhigam"
    And the NYU Pay balance of "jk7425@nyu.edu" should be 550 credits
    And the NYU Pay balance of "as23662@nyu.edu" should be 100 credits

  Scenario: The daily limit resets the next day
    Given I am logged in to NYU Pay as "jk7425@nyu.edu"
    And "jk7425@nyu.edu" has already sent 500 credits yesterday
    When I send 500 credits to "Abhigam Shah"
    Then I should see "Sent 500 credits to Abhigam"
    And the NYU Pay balance of "jk7425@nyu.edu" should be 100 credits
    And the NYU Pay balance of "as23662@nyu.edu" should be 550 credits

  # ---------- Story 3: Free daily limit ----------

  Scenario: Free student is warned when a send would pass the 50 credit daily limit
    Given I am logged in to NYU Pay as "ff1000@nyu.edu"
    And "ff1000@nyu.edu" has already sent 40 credits today
    When I send 20 credits to "Abhigam Shah"
    Then I should see "Daily transfer limit of 50 credits reached"
    And the NYU Pay balance of "ff1000@nyu.edu" should be 120 credits
    And the NYU Pay balance of "as23662@nyu.edu" should be 50 credits

  Scenario: Free student sends 50 credits, pays the fee and uses the full daily limit
    Given I am logged in to NYU Pay as "ff1000@nyu.edu"
    When I send 50 credits to "Abhigam Shah"
    Then I should see "Sent 50 credits to Abhigam"
    And the NYU Pay balance of "ff1000@nyu.edu" should be 69 credits
    And the NYU Pay balance of "as23662@nyu.edu" should be 100 credits

  Scenario: Free student who has sent exactly 50 credits cannot send 1 more
    Given I am logged in to NYU Pay as "ff1000@nyu.edu"
    And "ff1000@nyu.edu" has already sent 50 credits today
    When I send 1 credits to "Abhigam Shah"
    Then I should see "Daily transfer limit of 50 credits reached"
    And the NYU Pay balance of "ff1000@nyu.edu" should be 120 credits
    And the NYU Pay balance of "as23662@nyu.edu" should be 50 credits

  # ---------- Story 4: Finding the recipient ----------

  Scenario: Student finds a recipient by their NYU email
    Given I am logged in to NYU Pay as "jk7425@nyu.edu"
    When I visit the send credits page
    And I search for "as23662@nyu.edu"
    And I choose "Abhigam Shah" from the search results
    And I fill in the amount with "20"
    And I press "Send Credits"
    Then I should see "Sent 20 credits to Abhigam"
    And the NYU Pay balance of "as23662@nyu.edu" should be 70 credits

  Scenario: Student types the recipient's name in lowercase
    Given I am logged in to NYU Pay as "jk7425@nyu.edu"
    When I visit the send credits page
    And I type "abhigam shah" as the recipient
    And I fill in the amount with "20"
    And I press "Send Credits"
    Then I should see "Sent 20 credits to Abhigam"

  Scenario: Two students share the typed name
    Given the following NYU Pay users exist:
      | name         | email               | role    | tier | balance |
      | Abhigam Shah | abhigam.two@nyu.edu | student | free | 0       |
    And I am logged in to NYU Pay as "jk7425@nyu.edu"
    When I visit the send credits page
    And I type "Abhigam Shah" as the recipient
    And I fill in the amount with "20"
    And I press "Send Credits"
    Then I should see "More than one student is named that. Search and pick the right one from the list."
    And the NYU Pay balance of "as23662@nyu.edu" should be 50 credits

  Scenario: Nobody matches the typed recipient
    Given I am logged in to NYU Pay as "jk7425@nyu.edu"
    When I visit the send credits page
    And I type "Nobody At All" as the recipient
    And I fill in the amount with "20"
    And I press "Send Credits"
    Then I should see "We couldn't find that student. Search by name or NYU email and pick them from the list."
