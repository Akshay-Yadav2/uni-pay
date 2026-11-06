Given("an admin user exists with email {string}") do |email|
  User.create!(email: email, password: DEFAULT_TEST_PASSWORD, role: "admin")
end

Given("a student user exists with email {string}") do |email|
  User.create!(email: email, password: DEFAULT_TEST_PASSWORD, role: "student")
end
