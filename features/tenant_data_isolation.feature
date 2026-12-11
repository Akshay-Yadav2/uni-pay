Feature: Tenant data isolation
  As an admin
  I want students to only see their own campus, while I can look across every campus
  So that one campus's data and credits never leak into another's, and nothing waits on a missing admin

  Background:
    Given the tenants "NYU Tandon" and "NYU Stern" exist
    And a "NYU Tandon" student "Ana Lopez" with email "ana@nyu.edu" and 120 credits
    And a "NYU Stern" student "Ben Carter" with email "ben@nyu.edu" and 75 credits

  # Happy path
  Scenario: Campus admin sees the wallets of their own students
    Given I am signed in as a "NYU Tandon" admin
    When I visit the admin wallets page
    Then I should see "Ana Lopez"
    And I should see "120 credits"
    And I should not see "Ben Carter"

  # Happy path
  Scenario: Admin switches to another campus's wallets
    Given I am signed in as a "NYU Tandon" admin
    When I visit the admin wallets page
    And I select "NYU Stern" from "Campus"
    And I press "Show"
    Then I should see "Ben Carter"
    And I should see "75 credits"
    And I should not see "Ana Lopez"

  # Happy path
  Scenario: Admin sees every campus at once
    Given I am signed in as a "NYU Tandon" admin
    When I visit the admin wallets page
    And I select "All campuses" from "Campus"
    And I press "Show"
    Then I should see "Ana Lopez"
    And I should see "Ben Carter"

  # Sad path
  Scenario: Student cannot open the admin wallet pages
    Given I am signed in as a "NYU Tandon" student with 50 credits
    When I visit the admin wallets page
    Then I should see "You are not authorized to view that page."
    And I should not see "Ben Carter"

  # Edge case
  Scenario: Student cannot claim credits from another campus's event
    Given a "NYU Tandon" event "Robotics Night" worth 30 credits with check-in open
    And I am signed in as a "NYU Stern" student with 50 credits
    When I scan the QR code for "Robotics Night"
    Then I should see "This event is only open to NYU Tandon students."
    And I should not see "Claim credits"
    And my wallet balance should be 50 credits

  # Edge case
  Scenario: University-wide events pay students from any campus
    Given a campus event "NYU Welcome Week" worth 20 credits with check-in open
    And I am signed in as a "NYU Stern" student with 50 credits
    When I scan the QR code for "NYU Welcome Week"
    And I press "Claim credits"
    Then I should see "You earned 20 credits for NYU Welcome Week!"
    And my wallet balance should be 70 credits
