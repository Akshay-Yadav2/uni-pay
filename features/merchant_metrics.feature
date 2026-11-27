Feature: Merchant Vendor Income Metrics
  As a merchant
  I want to view and filter my income
  So that I can track and analyze my business performance

  Background:
    Given the following NYU Pay users exist:
      | name          | email         | role     | balance |
      | Maya Student  | maya@nyu.edu  | student  | 500     |
      | Casey Cashier | casey@nyu.edu | merchant | 0       |
    And the NYU Pay users all belong to the campus "NYU Tandon"
    And "casey@nyu.edu" is staff at the merchant "Tandon Cafe"
    And I am logged in to NYU Pay as "casey@nyu.edu"

  Scenario: Merchant views today's total income
    Given "Tandon Cafe" has a completed sale of 30 credits to "maya@nyu.edu" on "today"
    And "Tandon Cafe" has a completed sale of 20 credits to "maya@nyu.edu" on "today"
    When I follow "Metrics"
    Then I should see "Total income: 50 credits"

  Scenario: Only this merchant's completed sales count toward income
    Given "Tandon Cafe" has a completed sale of 30 credits to "maya@nyu.edu" on "today"
    And "Tandon Cafe" has a pending sale of 99 credits to "maya@nyu.edu" on "today"
    And "Campus Bookstore" has a completed sale of 70 credits to "maya@nyu.edu" on "today"
    When I follow "Metrics"
    Then I should see "Total income: 30 credits"

  Scenario: Merchant filters income over a date range
    Given "Tandon Cafe" has a completed sale of 20 credits to "maya@nyu.edu" on "3 days ago"
    And "Tandon Cafe" has a completed sale of 40 credits to "maya@nyu.edu" on "yesterday"
    And "Tandon Cafe" has a completed sale of 30 credits to "maya@nyu.edu" on "today"
    When I follow "Metrics"
    And I filter the metrics from "yesterday" to "today"
    Then I should see "Total income: 70 credits"

  Scenario: Merchant looks at a single day in the past
    Given "Tandon Cafe" has a completed sale of 20 credits to "maya@nyu.edu" on "3 days ago"
    And "Tandon Cafe" has a completed sale of 30 credits to "maya@nyu.edu" on "today"
    When I follow "Metrics"
    And I filter the metrics from "3 days ago" to "3 days ago"
    Then I should see "Total income: 20 credits"
    And I should not see "50 credits"

  Scenario: Merchant compares income day by day
    Given "Tandon Cafe" has a completed sale of 20 credits to "maya@nyu.edu" on "yesterday"
    And "Tandon Cafe" has a completed sale of 30 credits to "maya@nyu.edu" on "today"
    When I follow "Metrics"
    And I filter the metrics from "yesterday" to "today"
    Then I should see "Income by day"
    And I should see "Total income: 50 credits"

  Scenario: Merchant with no sales sees a zero total and a friendly message
    When I follow "Metrics"
    Then I should see "Total income: 0 credits"
    And I should see "No sales data available."

  Scenario: Merchant enters an invalid date range
    Given "Tandon Cafe" has a completed sale of 30 credits to "maya@nyu.edu" on "today"
    When I follow "Metrics"
    And I filter the metrics from "today" to "3 days ago"
    Then I should see "Invalid date range."
    And I should not see "Total income"
