
# Feature 3: Manage Personal Profile

Given('I am logged in for profile management') do
  @student = User.create!(
    name: 'Profile Student',
    email: 'profile.student@nyu.edu',
    password: 'Password123!',
    password_confirmation: 'Password123!'
  )

  visit '/login'
  fill_in 'NYU Email', with: 'profile.student@nyu.edu'
  fill_in 'Password', with: 'Password123!'
  click_button 'Log in'
end

Given('I am logged in for profile management as a {string}') do |role|
  @student = User.create!(
    name: 'Profile Staff',
    email: 'profile.staff@nyu.edu',
    password: 'Password123!',
    password_confirmation: 'Password123!',
    role: role
  )

  visit '/login'
  fill_in 'NYU Email', with: 'profile.staff@nyu.edu'
  fill_in 'Password', with: 'Password123!'
  click_button 'Log in'
end

Then('I should see my role is {string}') do |role_name|
  expect(page).to have_css('section.role-section h2', text: 'Your role')
  expect(page).to have_css('section.role-section .role-name', text: role_name)
end

Given('I am not logged in for profile management') do
  Capybara.reset_sessions!
end

When('I visit my profile page') do
  visit '/profile'
end

Then('I should see my profile name and NYU email') do
  expect(page).to have_content('profile.student@nyu.edu')
  expect(page).to have_content(@student.name)
end

Then('I should be redirected to login for profile access') do
  expect(page).to have_current_path('/login')
end

When('I visit the edit profile page') do
  visit '/profile/edit'
end

When('I change my display name to {string}') do |name|
  fill_in 'Display name', with: name
end

When('I save my profile changes') do
  click_button 'Save changes'
end

Then('I should see {string} on my profile') do |name|
  expect(page).to have_content(name)
end

Then('I should see a display name validation error') do
  expect(page).to have_content("can't be blank")
end

Given('another registered user exists') do
  @other_user = User.create!(
    name: 'Other Student',
    email: 'another.student@nyu.edu',
    password: 'Password123!',
    password_confirmation: 'Password123!'
  )
end

When("I try to update another user's profile") do
  page.driver.submit(
    :patch,
    '/profile',
    {
      id: @other_user.id,
      user: {
        id: @other_user.id,
        name: 'Attempted Override'
      }
    }
  )
end

Then("the other user's profile should remain unchanged") do
  expect(@other_user.reload.name).to eq('Other Student')
end

Then('only my own profile should be updated') do
  expect(@student.reload.name).to eq('Attempted Override')
end

When('I visit the change password page') do
  visit '/profile/password'
end

When('I enter {string} as my current profile password') do |password|
  fill_in 'Current password', with: password
end

When('I enter {string} as my new profile password') do |password|
  fill_in 'New password', with: password
  fill_in 'Confirm new password', with: password
end

When('I submit the password change') do
  click_button 'Update password'
end

Then('I should see a password updated message') do
  expect(page).to have_content('Password updated successfully')
end

Then('I should see an incorrect current password error') do
  expect(page).to have_content('Current password is incorrect')
end

Then('I should see a new password validation error') do
  expect(page).to have_content("Password can't be blank")
end

When('I change my profile password from {string} to {string}') do |old_password, new_password|
  visit '/profile/password'
  fill_in 'Current password', with: old_password
  fill_in 'New password', with: new_password
  fill_in 'Confirm new password', with: new_password
  click_button 'Update password'
end

When('I log out of my profile session') do
  click_button 'Log out'
end

When('I log in with my new profile password {string}') do |password|
  visit '/login'
  fill_in 'NYU Email', with: 'profile.student@nyu.edu'
  fill_in 'Password', with: password
  click_button 'Log in'
end

Then('I should be logged in with my updated password') do
  expect(page).to have_current_path('/dashboard')
end
