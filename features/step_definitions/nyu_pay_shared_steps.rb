# frozen_string_literal: true

# Shared NYU Pay steps (users, login, generic page actions).
# Teammates: please reuse these instead of redefining them, otherwise
# Cucumber raises "Ambiguous match" errors.

DEFAULT_TEST_PASSWORD = "password123"

def nyu_pay_user(email)
  User.find_by!(email: email)
end

def nyu_pay_user_by_name(name)
  User.find_by!(name: name)
end

# ---------- Users and login ----------

Given("the following NYU Pay users exist:") do |table|
  table.hashes.each do |row|
    user = User.create!(
      name: row["name"],
      email: row["email"],
      password: DEFAULT_TEST_PASSWORD,
      role: row.fetch("role", "student"),
      tier: row.fetch("tier", "free")
    )
    user.create_wallet!(balance: row.fetch("balance", 0).to_i)
  end
end

Given("I am logged in to NYU Pay as {string}") do |email|
  @current_user = nyu_pay_user(email)
  visit login_path
  fill_in "NYU Email", with: email
  fill_in "Password", with: DEFAULT_TEST_PASSWORD
  click_button "Log in"
  expect(page).to have_content("Signed in successfully")
end

Given("the NYU Pay balance of {string} is {int} credits") do |email, credits|
  nyu_pay_user(email).wallet.update!(balance: credits)
end

Then("the NYU Pay balance of {string} should be {int} credits") do |email, credits|
  expect(nyu_pay_user(email).wallet.reload.balance).to eq(credits)
end

# ---------- Generic page actions ----------

When("I press {string}") do |button|
  click_button button
end

When("I follow {string}") do |link|
  click_link link
end

Then("I should see {string}") do |text|
  expect(page).to have_content(text)
end

Then("I should not see {string}") do |text|
  expect(page).not_to have_content(text)
end

Then("I should see a(n) {string} link") do |link|
  expect(page).to have_link(link)
end

Then("I should not see a(n) {string} button") do |button|
  expect(page).not_to have_button(button)
end
