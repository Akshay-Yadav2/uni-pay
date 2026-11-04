@wip
Feature: Merchant Vendor Income Metrics
  As a merchant
  I want to view and filter my income data
  So that I can analyze my business performance

  Scenario: Merchant views total income with existing transactions
    Given I am a signed-in merchant
    And I have a past transaction of $50.00
    When I visit the metrics dashboard
    Then I should see my total income as "$50.00"

  Scenario: Merchant enters an invalid date range
    Given I am a signed-in merchant
    When I visit the metrics dashboard
    And I fill in "Start Date" with "2026-10-31"
    And I fill in "End Date" with "2026-10-01"
    And I press "Filter"
    Then I should see an error message "Invalid date range."
