# Generic Capybara steps shared by the feature files.
#
# "I press", "I follow", "I should see" and "I should not see" live in
# nyu_pay_shared_steps.rb. Defining them here as well made Cucumber raise
# "Ambiguous match" for every scenario that used them, so only the steps
# that are not defined anywhere else stay in this file.

When("I fill in {string} with {string}") do |field, value|
  fill_in field, with: value
end

Then("the {string} field should contain {string}") do |label, value|
  expect(page).to have_field(label, with: value)
end
