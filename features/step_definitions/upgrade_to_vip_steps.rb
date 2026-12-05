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
  click_button "Pay 200 credits"
end

Given("card payments are set up") do
  @fake_stripe = FakeStripeGateway.new
  VipCardCheckout.gateway = @fake_stripe
end

# rack_test cannot leave the app, so stop at the redirect to Stripe instead of following it.
When("I choose to pay for VIP by card") do
  visit membership_path
  page.driver.options[:follow_redirects] = false
  click_button "Pay $1.99 with card"
ensure
  page.driver.options[:follow_redirects] = true
end

Then("I should be sent to Stripe Checkout") do
  expect(page.driver.response.status).to eq(303)
  expect(page.driver.response.location).to eq(FakeStripeGateway::CHECKOUT_URL)
end

# Stripe sends the student back to our success page after they pay.
When("Stripe confirms the card payment from {string}") do |email|
  @fake_stripe.add_session(id: "cs_test_paid", user: nyu_pay_user(email))
  visit checkout_success_membership_path(session_id: "cs_test_paid")
end

When("I back out of Stripe Checkout") do
  visit membership_path(checkout: "canceled")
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
