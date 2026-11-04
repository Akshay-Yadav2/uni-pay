
@wip
Feature: Create a marketplace item
  As an authorized marketplace creator
  I want to create a marketplace item
  So that users can browse and access new marketplace items

  Background:
    Given I am signed in to the application

  Scenario: Successfully create a marketplace item
    Given I am an authorized marketplace creator
    When I submit a marketplace item with valid details
    Then the marketplace item should be created
    And I should see a confirmation message

  Scenario: Prevent creation when required details are missing
    Given I am an authorized marketplace creator
    When I submit a marketplace item with a missing required field
    Then the marketplace item should not be created
    And I should see a validation error

  Scenario: Prevent unauthorized users from creating marketplace items
    Given I am signed in as a regular user
    When I try to access the create marketplace item form
    Then I should be denied access to the form
    And no marketplace item should be created

  Scenario: Reject whitespace-only item details
    Given I am an authorized marketplace creator
    When I submit a marketplace item with whitespace-only required details
    Then the marketplace item should not be created
    And I should see a validation error
