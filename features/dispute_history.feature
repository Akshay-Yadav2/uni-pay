Feature: Dispute history for admins and moderators
  As an admin or support moderator
  I want to see the disputes that have already been decided
  So that I can check what was reversed or rejected, by whom and why

  Background:
    Given the following Uni Pay users exist:
      | name         | email          | role      | tier | balance |
      | Ada Admin    | admin@nyu.edu  | admin     | vip  | 0       |
      | Mia Mod      | mod@nyu.edu    | moderator | free | 0       |
      | Akshay Yadav | ay3417@nyu.edu | student   | vip  | 200     |
      | Maya Rao     | mr1234@nyu.edu | student   | free | 50      |
    And the following transfers exist:
      | reference | sender         | recipient      | amount | status    | created_at       |
      | T-1001    | ay3417@nyu.edu | mr1234@nyu.edu | 25     | completed | 2026-10-22 12:30 |
      | T-1002    | mr1234@nyu.edu | ay3417@nyu.edu | 10     | completed | 2026-10-23 09:15 |

  Scenario: A reversed dispute moves from the open list to the history
    Given transfer "T-1001" has an open dispute from "ay3417@nyu.edu" with reason "Sent to the wrong person"
    And I am logged in to Uni Pay as "admin@nyu.edu"
    When I visit the admin disputes page
    And I review the dispute for transfer "T-1001"
    And I fill in "Resolution note" with "Wrong recipient"
    And I press "Reverse transaction"
    Then I should not see "T-1001" in the open disputes list
    And the dispute history should show "T-1001" as "Reversed" by "admin@nyu.edu" with note "Wrong recipient"

  Scenario: A moderator sees disputes an admin already decided
    Given transfer "T-1002" had a dispute from "mr1234@nyu.edu" rejected by "admin@nyu.edu" with note "The recipient was correct"
    And I am logged in to Uni Pay as "mod@nyu.edu"
    When I follow "Disputes"
    Then the dispute history should show "T-1002" as "Rejected" by "admin@nyu.edu" with note "The recipient was correct"
    When I view the decided dispute for transfer "T-1002"
    Then I should see "This dispute was rejected: The recipient was correct"

  Scenario: Open disputes stay out of the history
    Given transfer "T-1001" has an open dispute from "ay3417@nyu.edu" with reason "Sent to the wrong person"
    And I am logged in to Uni Pay as "mod@nyu.edu"
    When I visit the admin disputes page
    Then I should see "T-1001" in the open disputes list
    And I should see "No decided disputes yet"
