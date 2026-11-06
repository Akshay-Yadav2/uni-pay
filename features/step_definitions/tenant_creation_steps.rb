When("I visit {string}") do |path|
  visit path
end

Then("I should be on the login page") do
  expect(page).to have_current_path(login_path)
end
