# Step definitions for features/welcome_credits.feature

Given("{string} is waiting for approval to join {string}") do |email, campus_name|
  nyu_pay_user(email).update!(tenant: nil, requested_tenant: Tenant.find_or_create_by!(name: campus_name))
end

When("{string} logs in while their campus request is pending") do |email|
  visit login_path
  fill_in "NYU Email", with: email
  fill_in "Password", with: DEFAULT_TEST_PASSWORD
  click_button "Log in"
  expect(page).to have_content("Your campus request is pending approval.")
end

When("I approve the campus request from {string}") do |email|
  visit admin_users_path
  within(:xpath, "//ul[@id='campus-requests']/li[contains(., '#{email}')]") { click_button "Approve campus" }
  expect(page).to have_content("Campus approved")
end
