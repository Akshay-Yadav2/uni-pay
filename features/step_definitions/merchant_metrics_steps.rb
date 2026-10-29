Given("I am a signed-in merchant") do
  @merchant = User.create!(email: 'merchant@example.com', password: 'password', role: 'merchant')
  visit new_user_session_path
  fill_in 'Email', with: @merchant.email
  fill_in 'Password', with: @merchant.password
  click_button 'Log in'
end

Given("I have a past transaction of ${float}") do |amount|
  Transaction.create!(merchant_id: @merchant.id, amount: amount, transaction_date: 1.day.ago)
end

When("I visit the metrics dashboard") do
  visit metrics_dashboard_path
end

Then("I should see my total income as {string}") do |total|
  expect(page).to have_content(total)
end
