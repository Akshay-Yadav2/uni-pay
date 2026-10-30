
# Partial step definitions for browsing the marketplace catalog.
#
# The current project does not yet contain marketplace routes,
# marketplace models, membership tiers, or authentication setup.
# These pending steps will be connected when those parts are defined.

Given('I am a signed-in marketplace member') do
  # TODO: Connect this step to the application's authentication setup.
  pending('Add marketplace member authentication test setup')
end

Given('the marketplace catalog contains listed items') do
  # TODO: Create marketplace items using the project's test factories.
  pending('Create marketplace catalog test data')
end

When('I open the marketplace catalog') do
  # TODO: Visit the marketplace catalog route once it is added.
  pending('Visit the marketplace catalog route')
end

Then('I should see the listed marketplace items') do
  # TODO: Check that the created marketplace items appear.
  pending('Assert listed marketplace items are visible')
end

Then('each listed item should show its credit cost') do
  # TODO: Check the displayed credit cost for each item.
  pending('Assert marketplace item credit costs are displayed')
end

Given('the catalog has no items for the selected tier') do
  # TODO: Set up catalog data with no matching tier.
  pending('Set up a catalog with no matching tier items')
end

When('I filter the marketplace catalog by that tier') do
  # TODO: Select the appropriate tier filter.
  pending('Apply the selected membership tier filter')
end

Then('I should see a no matching items message') do
  # TODO: Check the catalog's empty-results message.
  pending('Assert the no-results message is displayed')
end

Given('the catalog contains an item with no tier requirement') do
  # TODO: Create an item without a configured tier requirement.
  pending('Create an item without a tier requirement')
end

Then('I should see that item in the catalog') do
  # TODO: Check that the item appears in the catalog.
  pending('Assert the item without a tier requirement is visible')
end

Then('the item should not be shown as restricted to a higher tier') do
  # TODO: Check the item's availability indicator.
  pending('Assert the item is not incorrectly marked as restricted')
end
