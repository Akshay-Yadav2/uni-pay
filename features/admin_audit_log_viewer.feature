@wip
Feature: Admin audit log viewer
  As a System Administrator
  I want to browse, filter and inspect the audit log
  So that I can monitor and investigate activity on NYU Pay

  Background:
    Given the following NYU Pay users exist:
      | name          | email             | role     | tier | balance |
      | Ada Admin     | admin@nyu.edu     | admin    | vip  | 0       |
      | Mo Merchant   | merchant@nyu.edu  | merchant | free | 0       |
      | Akshay Yadav  | ay3417@nyu.edu    | student  | vip  | 200     |
      | Maya Rao      | mr1234@nyu.edu    | student  | free | 50      |
    And the following audit log entries exist:
      | email          | event                | record_type | record_id | source_ip    | created_at       |
      | ay3417@nyu.edu | auth.login           | User        | 3         | 10.0.0.5     | 2026-10-20 09:00 |
      | ay3417@nyu.edu | tier.upgrade         | User        | 3         | 10.0.0.5     | 2026-10-21 10:15 |
      | ay3417@nyu.edu | transaction.paydrop  | Transfer    | 41        | 10.0.0.5     | 2026-10-22 12:30 |
      | admin@nyu.edu  | transaction.reversal | Transfer    | 41        | 192.168.1.10 | 2026-10-23 16:45 |
      | mr1234@nyu.edu | auth.login           | User        | 4         | 10.0.0.9     | 2026-10-24 08:05 |

  # ---------- Happy paths ----------

  Scenario: Admin sees the audit log newest first
    Given I am logged in to NYU Pay as "admin@nyu.edu"
    When I visit the admin audit log page
    Then the audit log table should include "transaction.reversal" by "admin@nyu.edu"
    And "auth.login" by "mr1234@nyu.edu" should appear above "transaction.reversal" by "admin@nyu.edu"
    And "tier.upgrade" by "ay3417@nyu.edu" should appear above "auth.login" by "ay3417@nyu.edu"

  Scenario: Admin filters the audit log by event type
    Given I am logged in to NYU Pay as "admin@nyu.edu"
    When I visit the admin audit log page
    And I select "transaction.reversal" from the audit log "Event type" filter
    And I press "Filter"
    Then I should see 1 entry in the audit log table
    And the audit log table should include "transaction.reversal" by "admin@nyu.edu"

  Scenario: Admin filters the audit log by user email and date range
    Given I am logged in to NYU Pay as "admin@nyu.edu"
    When I visit the admin audit log page
    And I fill in the audit log "User email" filter with "ay3417@nyu.edu"
    And I fill in the audit log "From" filter with "2026-10-21"
    And I fill in the audit log "To" filter with "2026-10-22"
    And I press "Filter"
    Then I should see 2 entries in the audit log table
    And the audit log table should include "tier.upgrade" by "ay3417@nyu.edu"
    And the audit log table should include "transaction.paydrop" by "ay3417@nyu.edu"

  Scenario: Admin opens one audit entry to see what changed
    Given the "tier.upgrade" audit entry recorded the change "tier" from "free" to "vip"
    And I am logged in to NYU Pay as "admin@nyu.edu"
    When I visit the admin audit log page
    And I open the "tier.upgrade" audit log entry
    Then I should see "Source IP: 10.0.0.5"
    And I should see the change "tier" from "free" to "vip"
    And I should see a "Back to audit log" link

  # ---------- Sad paths ----------

  Scenario Outline: Non-admin users cannot open the audit log
    Given I am logged in to NYU Pay as "<email>"
    When I visit the admin audit log page
    Then I should see "You are not authorized to access this page"
    And I should not see the audit log table
    And an "authorization.denied" audit entry should be recorded for "<email>"

    Examples:
      | email            |
      | ay3417@nyu.edu   |
      | merchant@nyu.edu |

  Scenario: Students do not see the Audit Log link in the navigation
    Given I am logged in to NYU Pay as "ay3417@nyu.edu"
    Then I should not see an "Audit Log" link in the navigation

  # ---------- Edge cases ----------

  Scenario: Filters that match nothing show an empty state
    Given I am logged in to NYU Pay as "admin@nyu.edu"
    When I visit the admin audit log page
    And I fill in the audit log "User email" filter with "nobody@nyu.edu"
    And I press "Filter"
    Then I should see "No audit log entries match these filters"
    And I should see 0 entries in the audit log table

  Scenario: An end date before the start date is rejected
    Given I am logged in to NYU Pay as "admin@nyu.edu"
    When I visit the admin audit log page
    And I fill in the audit log "From" filter with "2026-10-24"
    And I fill in the audit log "To" filter with "2026-10-20"
    And I press "Filter"
    Then I should see "End date must be after start date"

  Scenario: Audit entries are read-only
    Given I am logged in to NYU Pay as "admin@nyu.edu"
    When I visit the admin audit log page
    Then I should not see a "Delete" button
    And I should not see an "Edit" link in the audit log table

  Scenario: The audit log is paginated 50 entries per page
    Given there are 60 additional "auth.login" audit entries for "mr1234@nyu.edu"
    And I am logged in to NYU Pay as "admin@nyu.edu"
    When I visit the admin audit log page
    Then I should see 50 entries in the audit log table
    When I follow "Next"
    Then I should see at least 1 entry in the audit log table
    And I should see a "Previous" link
