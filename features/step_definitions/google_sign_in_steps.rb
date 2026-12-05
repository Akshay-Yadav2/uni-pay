# Step definitions for signing in and signing up with Google.
# OmniAuth's test mode stands in for Google (see features/support/omniauth.rb).

Given("Google will sign me in as {string}") do |email|
  mock_google_account(email: email)
end

Given("Google will sign me in as {string} named {string}") do |email, name|
  mock_google_account(email: email, name: name)
end

When("I select {string} from {string}") do |option, field|
  select option, from: field
end
