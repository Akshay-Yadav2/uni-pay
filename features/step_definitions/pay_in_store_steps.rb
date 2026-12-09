# Step definitions for Pay in store: the student makes a code, and the cashier enters it at
# the checkout terminal in a separate browser session (their own device).
#
# Login, balances and the generic "I press" / "I should see" steps live in
# nyu_pay_shared_steps.rb; the terminal steps live in merchant_checkout_steps.rb.

When("I visit the Pay in store page") do
  visit pay_in_store_path
end

When("I get a Pay in store code for {int} credits") do |credits|
  visit pay_in_store_path
  fill_in "Amount", with: credits
  click_button "Get a code"
end

When("{int} minutes pass") do |minutes|
  travel minutes.minutes
end

When("{string} enters my Pay in store code at the checkout terminal") do |cashier_email|
  code = @current_user.redemption_tokens.order(:created_at).last.code

  using_session("cashier") do
    visit login_path
    fill_in "NYU Email", with: cashier_email
    fill_in "Password", with: DEFAULT_TEST_PASSWORD
    click_button "Log in"
    visit new_merchant_checkout_path
    fill_in "Token Code", with: code
    click_button "Process Token"
  end
end

Then("the cashier should see {string}") do |text|
  using_session("cashier") { expect(page).to have_content(text) }
end

Then("the cashier should see {string} in today's payments") do |text|
  using_session("cashier") { expect(page).to have_css("section.todays-payments tbody tr", text: text) }
end
