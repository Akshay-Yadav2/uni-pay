# Steps for features/19_phone_number_verification.feature

Given('I am a signed-in student without a verified phone number') do
  @user = User.create!(tenant: @tenant, email: 'rs10248@nyu.edu', password: 'password')

  visit new_user_session_path
  fill_in 'Email', with: @user.email
  fill_in 'Password', with: 'password'
  click_button 'Log in'
end

Given('I am on my profile page') do
  visit profile_path
end

Given('I am on the phone verification page') do
  visit new_phone_verification_path
end

Given('I have asked for a code for {string}') do |number|
  visit new_phone_verification_path
  fill_in 'Phone number', with: number
  click_button 'Send code'
end

Then('{int} SMS should have been sent to {string}') do |count, number|
  expect(FakeTwilio.messages.count { |m| m.to == number }).to eq(count)
end

Then('my phone number should be verified as {string}') do |number|
  expect(@user.reload).to have_attributes(phone_number: number)
  expect(@user).to be_phone_verified
end

Then('my phone number should not be verified') do
  expect(@user.reload).not_to be_phone_verified
end

Then('I should be on the phone verification page') do
  expect(page).to have_current_path(new_phone_verification_path)
end
