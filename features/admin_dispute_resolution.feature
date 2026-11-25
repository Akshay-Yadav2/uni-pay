Feature: Admin dispute resolution and transaction reversal
  As a System Administrator
  I want to review disputed transfers and reverse the ones that were made in error
  So that students get their credits back when a transfer went wrong

  Background:
    Given the following NYU Pay users exist:
      | name         | email            | role      | tier | balance |
      | Ada Admin    | admin@nyu.edu    | admin     | vip  | 0       |
      | Mo Merchant  | merchant@nyu.edu | merchant  | free | 0       |
      | Mia Mod      | mod@nyu.edu      | moderator | free | 0       |
      | Akshay Yadav | ay3417@nyu.edu   | student   | vip  | 200     |
      | Maya Rao     | mr1234@nyu.edu   | student   | free | 50      |
      | Free Fred    | ff9999@nyu.edu   | student   | free | 100     |
    And the following transfers exist:
      | reference | sender         | recipient      | amount | status    | created_at       |
      | T-1001    | ay3417@nyu.edu | mr1234@nyu.edu | 25     | completed | 2026-10-22 12:30 |
      | T-1002    | mr1234@nyu.edu | ay3417@nyu.edu | 10     | completed | 2026-10-23 09:15 |

  # ---------- Story 1: a student opens a dispute ----------

  Scenario: Student disputes a transfer they sent
    Given I am logged in to NYU Pay as "ay3417@nyu.edu"
    When I open a dispute on transfer "T-1001" with reason "Sent to the wrong person"
    Then I should see "Dispute opened for transfer T-1001"
    And transfer "T-1001" should have an open dispute

  Scenario: A dispute needs a reason
    Given I am logged in to NYU Pay as "ay3417@nyu.edu"
    When I open a dispute on transfer "T-1001" with reason ""
    Then I should see "Reason can't be blank"
    And transfer "T-1001" should not have an open dispute

  Scenario: Students cannot dispute someone else's transfer
    Given I am logged in to NYU Pay as "ff9999@nyu.edu"
    When I try to open the dispute page for transfer "T-1001"
    Then I should see "You can only dispute your own transfers"
    And transfer "T-1001" should not have an open dispute

  Scenario: A transfer can only have one open dispute
    Given transfer "T-1001" has an open dispute from "ay3417@nyu.edu" with reason "Sent to the wrong person"
    And I am logged in to NYU Pay as "ay3417@nyu.edu"
    When I open a dispute on transfer "T-1001" with reason "Asking again"
    Then I should see "This transfer already has an open dispute"

  # ---------- Story 2: an admin resolves the dispute ----------

  Scenario: Admin reverses a disputed transfer
    Given transfer "T-1001" has an open dispute from "ay3417@nyu.edu" with reason "Sent to the wrong person"
    And I am logged in to NYU Pay as "admin@nyu.edu"
    When I visit the admin disputes page
    Then I should see "T-1001" in the open disputes list
    When I review the dispute for transfer "T-1001"
    Then I should see "Sent to the wrong person"
    When I fill in "Resolution note" with "Confirmed with both students: wrong recipient"
    And I press "Reverse transaction"
    Then I should see "Transfer T-1001 reversed"
    And the NYU Pay balance of "ay3417@nyu.edu" should be 225 credits
    And the NYU Pay balance of "mr1234@nyu.edu" should be 25 credits
    And transfer "T-1001" should have status "reversed"
    And the dispute on transfer "T-1001" should be "resolved"
    And the reversal of transfer "T-1001" should be recorded in the audit log by "admin@nyu.edu"

  Scenario: Admin rejects a dispute and no credits move
    Given transfer "T-1001" has an open dispute from "ay3417@nyu.edu" with reason "Changed my mind"
    And I am logged in to NYU Pay as "admin@nyu.edu"
    When I visit the admin disputes page
    And I review the dispute for transfer "T-1001"
    And I fill in "Resolution note" with "The recipient was correct"
    And I press "Reject dispute"
    Then I should see "Dispute for transfer T-1001 rejected"
    And the NYU Pay balance of "ay3417@nyu.edu" should be 200 credits
    And the NYU Pay balance of "mr1234@nyu.edu" should be 50 credits
    And transfer "T-1001" should have status "completed"
    And the dispute on transfer "T-1001" should be "rejected"
    And I should not see "T-1001" in the open disputes list

  # ---------- Story 3: safety rules (sad paths and edge cases) ----------

  Scenario: A resolution note is required
    Given transfer "T-1001" has an open dispute from "ay3417@nyu.edu" with reason "Sent to the wrong person"
    And I am logged in to NYU Pay as "admin@nyu.edu"
    When I visit the admin disputes page
    And I review the dispute for transfer "T-1001"
    And I press "Reverse transaction"
    Then I should see "Resolution note can't be blank"
    And transfer "T-1001" should have status "completed"

  Scenario: A transfer is not reversed when the recipient no longer has the credits
    Given transfer "T-1001" has an open dispute from "ay3417@nyu.edu" with reason "Sent to the wrong person"
    And the NYU Pay balance of "mr1234@nyu.edu" is 10 credits
    And I am logged in to NYU Pay as "admin@nyu.edu"
    When I visit the admin disputes page
    And I review the dispute for transfer "T-1001"
    And I fill in "Resolution note" with "Wrong recipient"
    And I press "Reverse transaction"
    Then I should see "Recipient balance is too low to reverse this transfer"
    And the NYU Pay balance of "ay3417@nyu.edu" should be 200 credits
    And the NYU Pay balance of "mr1234@nyu.edu" should be 10 credits
    And the dispute on transfer "T-1001" should be "open"

  Scenario: A transfer cannot be reversed twice
    Given transfer "T-1002" has already been reversed
    And I am logged in to NYU Pay as "admin@nyu.edu"
    When I visit the admin transfer page for "T-1002"
    Then I should see "This transfer was reversed"
    And I should not see a "Reverse transaction" button

  Scenario Outline: Only admins can open the disputes page
    Given I am logged in to NYU Pay as "<email>"
    When I visit the admin disputes page
    Then I should see "You are not authorized to access this page"
    And I should not see the open disputes list

    Examples:
      | email            |
      | ay3417@nyu.edu   |
      | merchant@nyu.edu |

  # ---------- Story 4: support moderators handle disputes ----------

  Scenario: A moderator reverses a disputed transfer
    Given transfer "T-1001" has an open dispute from "ay3417@nyu.edu" with reason "Sent to the wrong person"
    And I am logged in to NYU Pay as "mod@nyu.edu"
    When I follow "Disputes"
    And I review the dispute for transfer "T-1001"
    And I fill in "Resolution note" with "Wrong recipient, checked with both students"
    And I press "Reverse transaction"
    Then I should see "Transfer T-1001 reversed"
    And the NYU Pay balance of "ay3417@nyu.edu" should be 225 credits
    And the reversal of transfer "T-1001" should be recorded in the audit log by "mod@nyu.edu"

  Scenario: A moderator cannot open the rest of the admin pages
    Given I am logged in to NYU Pay as "mod@nyu.edu"
    When I visit the admin audit log page
    Then I should see "You are not authorized to access this page"
    And I should not see a "Manage users" link in the navigation
