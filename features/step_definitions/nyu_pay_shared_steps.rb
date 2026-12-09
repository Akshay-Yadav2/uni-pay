# frozen_string_literal: true

# Shared Uni Pay steps (users, login, balances, transfer history, generic page actions).
# Based on Akshay's shared steps (606508c). Teammates: please reuse these instead of
# redefining them, otherwise Cucumber raises "Ambiguous match" errors.

DEFAULT_TEST_PASSWORD = "password123"

def nyu_pay_user(email)
  User.find_by!(email: email)
end

def nyu_pay_user_by_name(name)
  User.find_by!(name: name)
end

# Records a completed transfer from the sender to some other user without touching
# balances, so scenarios can set up how much has already been sent on a given day.
def record_past_transfer(sender_email, credits, at:)
  sender = nyu_pay_user(sender_email)
  Transfer.create!(
    sender: sender,
    recipient: User.where.not(id: sender.id).first,
    amount: credits,
    fee: 0,
    channel: "standard",
    status: "completed",
    created_at: at
  )
end

# ---------- Users and login ----------

Given("the following Uni Pay users exist:") do |table|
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

Given("I am logged in to Uni Pay as {string}") do |email|
  @current_user = nyu_pay_user(email)
  visit login_path
  fill_in "NYU Email", with: email
  fill_in "Password", with: DEFAULT_TEST_PASSWORD
  click_button "Log in"
  expect(page).to have_content("Signed in successfully")
end

# ---------- Balances and transfer history ----------

Given("the Uni Pay balance of {string} is {int} credits") do |email, credits|
  nyu_pay_user(email).wallet.update!(balance: credits)
end

Given("{string} has already sent {int} credits today") do |email, credits|
  record_past_transfer(email, credits, at: Time.current)
end

Given("{string} has already sent {int} credits yesterday") do |email, credits|
  record_past_transfer(email, credits, at: Time.zone.yesterday.noon)
end

Then("the Uni Pay balance of {string} should be {int} credits") do |email, credits|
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
