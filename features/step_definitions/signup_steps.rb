
# Step definitions for Feature 1: NYU email signup

Given('I am on the signup page') do
  visit '/signup'
end

When('I enter {string} in the email field') do |email|
  @signup_email = email
  fill_in 'Email', with: email
end

When('I enter {string} in the password field') do |password|
  fill_in 'Password', with: password
end

When('I submit the signup form') do
  click_button 'Sign up'
end

Then('I should be redirected to the dashboard') do
  expect(page).to have_current_path('/dashboard')
end

When('I leave the email field empty') do
  @signup_email = ''
  fill_in 'Email', with: ''
end

Then('I should see an email required error') do
  expect(page).to have_content("Email can't be blank")
end

Then('I should see an invalid NYU email error') do
  expect(page).to have_content('NYU email required')
end

Then('no account should be created') do
  expect(Student.where(email: @signup_email).count).to eq(0)
end

Given('a student account exists with email {string}') do |email|
  @existing_student = Student.create!(email: email)
end

Then('I should see a duplicate email error') do
  expect(page).to have_content('Email has already been taken')
end

Then('the registered email should be {string}') do |email|
  expect(Student.find_by(email: email)).not_to be_nil
end

Then('I should see a password required error') do
  expect(page).to have_content("Password can't be blank")
end
