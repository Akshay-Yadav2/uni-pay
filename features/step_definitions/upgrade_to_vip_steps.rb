# frozen_string_literal: true

# Step definitions for features/upgrade_to_vip.feature
# Author: Jayant Katiyar (jk7425)
# Users, login, balances and "I press" / "I should see" live in nyu_pay_shared_steps.rb.
# "I am not signed in" and "I should be on the sign in page" come from wallet_steps.rb.

When("I visit the membership page") do
  visit membership_path
end

When("I upgrade to VIP") do
  visit membership_path
  click_button "Upgrade to VIP"
end

Then("the NYU Pay tier of {string} should be {string}") do |email, tier|
  expect(nyu_pay_user(email).reload.tier).to eq(tier)
end

Then("the latest wallet entry for {string} should be {string} for {int} credits") do |email, description, amount|
  entry = nyu_pay_user(email).wallet.ledger_entries.newest_first.first
  expect(entry.description).to eq(description)
  expect(entry.amount).to eq(amount)
end

Then("the audit log should show {string} changing tier from {string} to {string}") do |email, from, to|
  audit = AuditLog.for_event("user.tier_change").where(user: nyu_pay_user(email)).newest_first.first
  expect(audit.audited_changes["tier"]).to eq([ from, to ])
end

Then("I should not see a(n) {string} button") do |label|
  expect(page).not_to have_button(label)
end
