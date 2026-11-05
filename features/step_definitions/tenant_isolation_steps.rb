# Step definitions for features/tenant_data_isolation.feature
# "I scan the QR code for" and "a campus event ... with check-in open" come from
# event_qr_credit_steps.rb; "I press", "I should see" and "I should not see" come from
# nyu_pay_shared_steps.rb; "my wallet balance should be" comes from receipt_steps.rb.

def sign_in_through_login_page(user)
  visit login_path
  fill_in "NYU Email", with: user.email
  fill_in "Password", with: "password123"
  click_button "Log in"
end

Given("the tenants {string} and {string} exist") do |first, second|
  Tenant.create!(name: first)
  Tenant.create!(name: second)
end

Given("a {string} student {string} with email {string} and {int} credits") do |tenant, name, email, credits|
  student = User.create!(name: name, email: email, password: "password123",
                         tenant: Tenant.find_by!(name: tenant))
  student.create_wallet!(balance: credits)
end

Given("I am signed in as a {string} admin") do |tenant|
  @user = User.create!(name: "Campus Admin", email: "admin@nyu.edu", password: "password123",
                       role: "admin", tenant: Tenant.find_by!(name: tenant))
  sign_in_through_login_page(@user)
end

Given("I am signed in as a {string} student with {int} credits") do |tenant, credits|
  @user = User.create!(name: "Signed In Student", email: "me@nyu.edu", password: "password123",
                       tenant: Tenant.find_by!(name: tenant))
  @user.create_wallet!(balance: credits)
  sign_in_through_login_page(@user)
end

Given("a {string} event {string} worth {int} credits with check-in open") do |tenant, title, credits|
  Event.create!(title: title, event_date: 1.hour.ago, credit_amount: credits,
                checkin_closes_at: 3.hours.from_now, tenant: Tenant.find_by!(name: tenant))
end

When("I visit the admin wallets page") do
  visit admin_wallets_path
end

When("I visit the admin wallet page for {string}") do |email|
  visit admin_wallet_path(User.find_by!(email: email).wallet)
end
