# Step definitions for features/view_wallet_balance.feature

Given("I am signed in as a {string} tier student with {int} credits") do |tier, credits|
  @user = User.create!(
    email: "student#{User.count + 1}@nyu.edu",
    password: "password123",
    tier: tier
  )
  @wallet = Wallet.create!(user: @user, balance: credits)

  visit login_path
  fill_in "NYU Email", with: @user.email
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
  expect(page).to have_current_path(login_path)
end

Then("I should see the alert {string}") do |message|
  expect(page).to have_content(message)
end

Given("my wallet has the following transactions:") do |table|
  table.hashes.each do |row|
    amount = row["amount"].to_i
    @wallet.ledger_entries.create!(
      description: row["description"],
      amount: amount,
      entry_type: amount.positive? ? "event_credit" : "redemption",
      created_at: row["days_ago"].to_i.days.ago
    )
  end
end

Given("my wallet has {int} transactions") do |count|
  count.times do |i|
    @wallet.ledger_entries.create!(
      description: "Event check-in ##{i + 1}",
      amount: 10,
      entry_type: "event_credit",
      created_at: (count - i).hours.ago
    )
  end
end

Given("I have already sent {int} credits today") do |amount|
  @wallet.ledger_entries.create!(
    description: "PayDrop to a friend",
    amount: -amount,
    entry_type: "transfer_out"
  )
end

Then("I should see {int} recent transactions") do |count|
  expect(page).to have_css("#recent-transactions tbody tr", count: count)
end

Then("the first recent transaction should be {string}") do |description|
  within(first("#recent-transactions tbody tr")) do
    expect(page).to have_content(description)
  end
end

Then("I should see a(n) {string} link") do |link_text|
  expect(page).to have_link(link_text)
end
