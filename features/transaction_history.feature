Feature: View transaction history
  As a student
  I want to see every credit that came in or went out of my wallet
  So that I can check where my credits went

  Background:
    Given the following NYU Pay users exist:
      | name           | email           | role    | tier | balance |
      | Jayant Katiyar | jk7425@nyu.edu  | student | vip  | 600     |
      | Fiona Free     | ff1000@nyu.edu  | student | free | 120     |
      | Abhigam Shah   | as23662@nyu.edu | student | free | 50      |
    And "jk7425@nyu.edu" has the following wallet entries:
      | description              | amount | type         | date       |
      | Event: HackNYU check-in  | 50     | event_credit | 2026-10-20 |
      | Sent to Abhigam Shah     | -20    | transfer_out | 2026-10-22 |
      | Received from Fiona Free | 30     | transfer_in  | 2026-10-25 |

  # ---------- Story 1: Full history ----------

  Scenario: Student sees all their entries, newest first
    Given I am logged in to NYU Pay as "jk7425@nyu.edu"
    When I visit my transaction history page
    Then I should see 3 entries in the history
    And the first history entry should be "Received from Fiona Free" for "+30"
    And I should see "Oct 20, 2026"
    And I should see "-20"

  # Needs the 2% platform fee from the send credits feature, which is on its own branch.
  @wip
  Scenario: A send shows up with its platform fee
    Given I am logged in to NYU Pay as "ff1000@nyu.edu"
    When I send 50 credits to "Abhigam Shah"
    And I visit my transaction history page
    Then the history should include "Transfer to Abhigam Shah" for "-50"
    And the history should include "Platform fee" for "-1"

  Scenario: Student does not see another student's entries
    Given "as23662@nyu.edu" has the following wallet entries:
      | description        | amount | type         | date       |
      | Event: Career Fair | 25     | event_credit | 2026-10-21 |
    And I am logged in to NYU Pay as "jk7425@nyu.edu"
    When I visit my transaction history page
    Then the history should not include "Event: Career Fair"

  Scenario: Student with no entries sees an empty message
    Given I am logged in to NYU Pay as "ff1000@nyu.edu"
    When I visit my transaction history page
    Then I should see "No transactions yet."

  Scenario: Visitor who is not signed in is sent to sign in
    Given I am not signed in
    When I visit my transaction history page
    Then I should be on the sign in page

  # ---------- Story 2: Filter by type ----------

  Scenario: Filtering by Sent shows only sent credits
    Given I am logged in to NYU Pay as "jk7425@nyu.edu"
    When I visit my transaction history page
    And I filter the history by "Sent"
    Then I should see 1 entry in the history
    And the first history entry should be "Sent to Abhigam Shah" for "-20"

  Scenario: Filtering by Received shows only received credits
    Given I am logged in to NYU Pay as "jk7425@nyu.edu"
    When I visit my transaction history page
    And I filter the history by "Received"
    Then I should see 1 entry in the history
    And the first history entry should be "Received from Fiona Free" for "+30"

  Scenario: Filter with no matches shows a message
    Given "as23662@nyu.edu" has the following wallet entries:
      | description        | amount | type         | date       |
      | Event: Career Fair | 25     | event_credit | 2026-10-21 |
    And I am logged in to NYU Pay as "as23662@nyu.edu"
    When I visit my transaction history page
    And I filter the history by "Sent"
    Then I should see "No transactions match this filter."

  # ---------- Story 3: Paging ----------

  Scenario: History with 30 entries is split across two pages
    Given "ff1000@nyu.edu" has 30 wallet entries
    And I am logged in to NYU Pay as "ff1000@nyu.edu"
    When I visit my transaction history page
    Then I should see 25 entries in the history
    When I follow "Next"
    Then I should see 5 entries in the history

  Scenario: History with exactly 25 entries fits on one page
    Given "ff1000@nyu.edu" has 25 wallet entries
    And I am logged in to NYU Pay as "ff1000@nyu.edu"
    When I visit my transaction history page
    Then I should see 25 entries in the history
    And there should be no next page link
