
# Step definitions for Feature 1: NYU email signup

Given('I am on the signup page') do
  Tenant.find_or_create_by!(name: 'NYU Tandon')
  visit '/signup'
end

When('I enter {string} in the email field') do |email|
  @signup_email = email
  fill_in 'NYU email', with: email
end

When('I enter {string} in the password field') do |password|
  @signup_password = password
  fill_in 'Password', with: password
end

When('I submit the signup form') do
  fill_in 'Name', with: 'Test Student'
  fill_in 'Confirm password', with: @signup_password.to_s
  select 'NYU Tandon', from: 'Campus'
  click_button 'Sign up'
end

Then('I should be redirected to the dashboard with campus approval pending') do
  expect(page).to have_current_path('/dashboard')
  expect(page).to have_content('Your request to join NYU Tandon is pending approval')
end

When('I leave the email field empty') do
  @signup_email = ''
  fill_in 'NYU email', with: ''
end

Then('I should see an email required error') do
  expect(page).to have_content("Email can't be blank")
end

Then('I should see an invalid NYU email error') do
  expect(page).to have_content('must be a valid NYU email address')
end

Then('no account should be created') do
  expect(User.where(email: @signup_email).count).to eq(0)
end

Given('a student account exists with email {string}') do |email|
  @existing_student = User.create!(
    name: 'Existing Student',
    email: email,
    password: 'Password123!',
    password_confirmation: 'Password123!'
  )
end

Then('I should see a duplicate email error') do
  expect(page).to have_content('Email has already been taken')
end

Then('the registered email should be {string}') do |email|
  expect(User.find_by(email: email)).not_to be_nil
end

Then('I should see a password required error') do
  expect(page).to have_content("Password can't be blank")
end
