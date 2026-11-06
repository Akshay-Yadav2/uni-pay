Given("an admin user exists with email {string}") do |email|
  User.create!(email: email, password: DEFAULT_TEST_PASSWORD, role: "admin")
end

Given("a student user exists with email {string}") do |email|
  User.create!(email: email, password: DEFAULT_TEST_PASSWORD, role: "student")
end

Given("the VIP daily transfer limit is {int} credits") do |limit|
  SystemParameter.create!(key: "vip_daily_transfer_limit", value: limit)
end
