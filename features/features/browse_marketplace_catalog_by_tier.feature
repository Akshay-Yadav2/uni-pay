
@wip
Feature: Browse marketplace catalog by tier
  As a signed-in marketplace member
  I want to browse marketplace items by membership tier
  So that I can find items that are relevant and available to me

  # Happy path
  Scenario: View listed marketplace items
    Given I am a signed-in marketplace member
    And the marketplace catalog contains listed items
    When I open the marketplace catalog
    Then I should see the listed marketplace items
    And each listed item should show its credit cost

  # Sad path
  Scenario: Filter the catalog when no items match a tier
    Given I am a signed-in marketplace member
    And the catalog has no items for the selected tier
    When I filter the marketplace catalog by that tier
    Then I should see a no matching items message

  # Edge case
  Scenario: Display an item with no tier requirement
    Given I am a signed-in marketplace member
    And the catalog contains an item with no tier requirement
    When I open the marketplace catalog
    Then I should see that item in the catalog
    And the item should not be shown as restricted to a higher tier
