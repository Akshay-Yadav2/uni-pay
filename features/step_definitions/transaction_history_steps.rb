# frozen_string_literal: true

# Step definitions for features/transaction_history.feature
# Author: Jayant Katiyar (jk7425)
# Users, login, "I follow" / "I should see" and the send flow come from
# nyu_pay_shared_steps.rb and send_credits_steps.rb.
# "I am not signed in" and "I should be on the sign in page" come from wallet_steps.rb.

HISTORY_ROWS = "#transaction-history tbody tr"

def add_wallet_entry(email, description:, amount:, type:, at:)
  LedgerEntry.create!(
    wallet: nyu_pay_user(email).wallet,
    description: description,
    amount: amount,
    entry_type: type,
    created_at: at
  )
end

# ---------- Setup ----------

Given("{string} has the following wallet entries:") do |email, table|
  table.hashes.each do |row|
    add_wallet_entry(email,
                     description: row["description"],
                     amount: row["amount"].to_i,
                     type: row["type"],
                     at: Time.zone.parse(row["date"]).noon)
  end
end

Given("{string} has {int} wallet entries") do |email, count|
  count.times do |i|
    add_wallet_entry(email,
                     description: "Event credit #{i + 1}",
                     amount: 10,
                     type: "event_credit",
                     at: (count - i).hours.ago)
  end
end

# ---------- Actions ----------

When("I visit my transaction history page") do
  visit wallet_transactions_path
end

When("I filter the history by {string}") do |type|
  select type, from: "Type"
  click_button "Filter"
end

# ---------- Assertions ----------

Then("I should see {int} entry/entries in the history") do |count|
  expect(page).to have_css(HISTORY_ROWS, count: count)
end

Then("the first history entry should be {string} for {string}") do |description, amount|
  within(first(HISTORY_ROWS)) do
    expect(page).to have_content(description)
    expect(page).to have_content(amount)
  end
end

Then("the history should include {string} for {string}") do |description, amount|
  row = find(HISTORY_ROWS, text: description)
  expect(row).to have_content(amount)
end

Then("the history should not include {string}") do |description|
  expect(page).not_to have_css(HISTORY_ROWS, text: description)
end

Then("there should be no next page link") do
  expect(page).not_to have_link("Next")
end
