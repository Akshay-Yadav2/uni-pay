# frozen_string_literal: true

# Step definitions for features/send_credits.feature
# Author: Jayant Katiyar (jk7425)
# Users, login, balances and "I press" / "I should see" live in nyu_pay_shared_steps.rb.

def send_credits_search(query)
  fill_in "Search NYU Pay users", with: query
  click_button "Search"
end

def send_credits_choose_recipient(name)
  within("#recipient-search-results") { choose name }
end

# ---------- Navigating the send flow ----------

When("I visit the send credits page") do
  visit new_transfer_path
end

When("I search for {string}") do |query|
  send_credits_search(query)
end

When("I choose {string} from the search results") do |name|
  send_credits_choose_recipient(name)
end

When("I type {string} as the recipient") do |name|
  fill_in "Recipient", with: name
end

When("I fill in the amount with {string}") do |amount|
  fill_in "Amount", with: amount
end

# Runs the whole flow (search, pick recipient, enter amount, send) in one step.
When("I send {int} credits to {string}") do |amount, recipient_name|
  visit new_transfer_path
  send_credits_search(recipient_name.split.first)
  send_credits_choose_recipient(recipient_name)
  fill_in "Amount", with: amount.to_s
  click_button "Send Credits"
end

# ---------- Assertions ----------

Then("a transaction should exist from {string} to {string} for {int} credits") do |sender_email, recipient_email, amount|
  transfer = Transfer.find_by(
    sender: nyu_pay_user(sender_email),
    recipient: nyu_pay_user(recipient_email),
    amount: amount
  )
  expect(transfer).to be_present
  expect(transfer.status).to eq("completed")
end
