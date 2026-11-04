# Step definitions for features/view_wallet_balance.feature

Given("I am signed in as a {string} tier student with {int} credits") do |tier, credits|
  @user = User.create!(
    email: "student#{User.count + 1}@nyu.edu",
    password: "password123",
    tier: tier
  )
  @wallet = Wallet.create!(user: @user, balance: credits)

  visit new_user_session_path
  fill_in "Email", with: @user.email
  fill_in "Password", with: "password123"
  click_button "Log in"
end

Given("I am not signed in") do
  # Make sure no session is carried over from an earlier scenario.
  Capybara.reset_sessions!
end

When("I visit my wallet page") do
  visit wallet_path
end

Then("the wallet should show {string}") do |text|
  expect(page).to have_content(text)
end

Then("I should be on the sign in page") do
  expect(page).to have_current_path(new_user_session_path)
end

Then("I should see the alert {string}") do |message|
  expect(page).to have_content(message)
end

Given("my wallet has the following transactions:") do |table|
  # table is a Cucumber::MultilineArgument::DataTable
  pending # Write code here that turns the phrase above into concrete actions
end

Given("my wallet has {int} transactions") do |count|
  pending # Write code here that turns the phrase above into concrete actions
end

Given("I have already sent {int} credits today") do |amount|
  pending # Write code here that turns the phrase above into concrete actions
end

Then("I should see {int} recent transactions") do |count|
  pending # Write code here that turns the phrase above into concrete actions
end

Then("the first recent transaction should be {string}") do |description|
  pending # Write code here that turns the phrase above into concrete actions
end

Then("I should see a(n) {string} link") do |link_text|
  pending # Write code here that turns the phrase above into concrete actions
end
