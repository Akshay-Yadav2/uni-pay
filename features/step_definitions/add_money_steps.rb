# frozen_string_literal: true

# Step definitions for features/add_money.feature
# Author: Jayant Katiyar (jk7425)
# "card payments are set up" comes from upgrade_to_vip_steps.rb (the same fake Stripe).
# Users, login, balances, "I follow" and "I should see" live in nyu_pay_shared_steps.rb.

When("I go to the home page") do
  visit dashboard_path
end

# rack_test cannot leave the app, so stop at the redirect to Stripe instead of following it.
def continue_to_payment
  page.driver.options[:follow_redirects] = false
  click_button "Continue to payment"
ensure
  page.driver.options[:follow_redirects] = true
end

When("I add ${int} to my wallet") do |dollars|
  visit new_wallet_top_up_path
  choose "$#{dollars}"
  continue_to_payment
end

When("I add a custom ${int} to my wallet") do |dollars|
  visit new_wallet_top_up_path
  choose "Other"
  fill_in "Other amount in dollars", with: dollars.to_s
  continue_to_payment
  # An amount we refuse sends the student back to the form with an alert.
  visit page.driver.response.location if page.driver.response.status == 302
end

Then("I should be sent to Stripe Checkout for ${float}") do |amount|
  expect(page.driver.response.status).to eq(303)
  expect(page.driver.response.location).to eq(FakeStripeGateway::CHECKOUT_URL)
  expect(@fake_stripe.created.last[:line_items].first[:price_data][:unit_amount]).to eq((amount * 100).round)
end

# Stripe sends the student back to our success page after they pay.
When("Stripe confirms the ${int} top-up from {string}") do |dollars, email|
  @fake_stripe.add_top_up_session(id: "cs_test_top_up", user: nyu_pay_user(email), dollars: dollars)
  visit success_wallet_top_up_path(session_id: "cs_test_top_up")
end

When("I come back from Stripe again") do
  visit success_wallet_top_up_path(session_id: "cs_test_top_up")
end

When("I back out of the Add money checkout") do
  visit new_wallet_top_up_path(checkout: "canceled")
end
