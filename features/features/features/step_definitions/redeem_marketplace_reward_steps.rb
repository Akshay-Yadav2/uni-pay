
# Step definitions for the marketplace reward redemption feature.
# These are intentionally pending until the team's authentication,
# marketplace routes, and model names are confirmed.

Given('I am signed in as a registered user') do
  pending('Implement using the project authentication flow once confirmed')
end

Given('my credit balance is {int}') do |balance|
  pending('Set up a registered user with the requested credit balance')
end

Given('an available reward named {string} costs {int} credits') do |name, cost|
  pending('Create an available marketplace reward using the agreed model')
end

Given('a reward named {string} costs {int} credits is unavailable') do |name, cost|
  pending('Create an unavailable marketplace reward using the agreed model')
end

When('I redeem the reward {string}') do |name|
  pending('Visit the confirmed marketplace route and submit the redemption')
end

When('I try to redeem the reward {string}') do |name|
  pending('Attempt redemption through the confirmed marketplace route')
end

When('I redeem the reward {string} once') do |name|
  pending('Submit one redemption through the confirmed marketplace route')
end

When('I submit the same redemption again') do
  pending('Repeat the same redemption request to verify duplicate protection')
end

Then('the reward redemption should be confirmed') do
  pending('Assert that the page shows successful redemption feedback')
end

Then('my credit balance should be {int}') do |balance|
  pending('Assert that the displayed or persisted credit balance matches')
end

Then('I should see an insufficient credits message') do
  pending('Assert that the insufficient-credit validation message is shown')
end

Then('my credit balance should remain {int}') do |balance|
  pending('Assert that a failed redemption did not change the balance')
end

Then('I should see a reward unavailable message') do
  pending('Assert that the unavailable-reward message is shown')
end

Then('the reward should not be redeemed twice') do
  pending('Assert that only one redemption record exists for this request')
end
