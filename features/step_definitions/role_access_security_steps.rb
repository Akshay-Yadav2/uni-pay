Given("a tenant named {string} exists") do |name|
  @tenant = Tenant.create!(name: name)
end

Given("an admin named {string} with email {string} belongs to {string}") do |name, email, tenant_name|
  User.create!(name: name, email: email, password: DEFAULT_TEST_PASSWORD,
               role: "admin", tenant: Tenant.find_by!(name: tenant_name))
end

Given("a student named {string} with email {string} belongs to {string}") do |name, email, tenant_name|
  User.create!(name: name, email: email, password: DEFAULT_TEST_PASSWORD,
               role: "student", tenant: Tenant.find_by!(name: tenant_name))
end

When("I select {string} as the role") do |role|
  select role, from: "Role"
end

When("I select {string} as the plan") do |plan|
  select plan, from: "Plan"
end

Then("I should be redirected to the home page") do
  expect(page).to have_current_path(root_path)
end
