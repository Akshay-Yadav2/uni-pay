
# Step definitions for Feature 2: Login and Logout

Given('a registered student exists') do
  @student_email = 'student@nyu.edu'
  @student_password = 'Password123!'
  @student = Student.create!(email: @student_email)
end

Given('I am on the login page') do
  visit '/login'
end

When('I enter {string} as my login email') do |email|
  fill_in 'Email', with: email
end

When('I enter {string} as my login password') do |password|
  fill_in 'Password', with: password
end

When('I submit the login form') do
  click_button 'Log in'
end

Then('I should be redirected to the dashboard after login') do
  expect(page).to have_current_path('/dashboard')
end

Then('I should see an invalid credentials error') do
  expect(page).to have_content('Invalid email or password')
end

Then('I should see a missing login field error') do
  expect(page).to have_content("Password can't be blank")
end

Given('I am logged in as a registered student') do
  @student = Student.create!(email: 'student@nyu.edu')
  visit '/login'
  fill_in 'Email', with: 'student@nyu.edu'
  fill_in 'Password', with: 'Password123!'
  click_button 'Log in'
end

When('I click the logout option') do
  click_link 'Log out'
end

Then('I should be redirected to the login page') do
  expect(page).to have_current_path('/login')
end

When('I visit the protected dashboard') do
  visit '/dashboard'
end

Then('I should still be logged in') do
  expect(page).to have_current_path('/dashboard')
  expect(page).to have_content('Dashboard')
end
