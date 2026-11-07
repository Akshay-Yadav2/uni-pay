# frozen_string_literal: true

Given("I am signed in as a registered user") do
  @redemption_tenant = Tenant.create!(name: "NYU Tandon")

  @redemption_user = User.create!(
    name: "Marketplace Student",
    email: "marketplace.student@nyu.edu",
    password: DEFAULT_TEST_PASSWORD,
    role: "student",
    tier: "free",
    tenant: @redemption_tenant
  )

  @redemption_user.create_wallet!(balance: 0)

  visit login_path
  fill_in "NYU Email", with: @redemption_user.email
  fill_in "Password", with: DEFAULT_TEST_PASSWORD
  click_button "Log in"

  expect(page).to have_content("Signed in successfully")
end

Given("my credit balance is {int}") do |balance|
  @redemption_user.wallet.update!(balance: balance)
end

Given("an available reward named {string} costs {int} credits") do |name, cost|
  @redemption_item = MarketplaceItem.create!(
    tenant: @redemption_tenant,
    name: name,
    credit_cost: cost,
    required_tier: "free",
    listed: true
  )
end

Given("a reward named {string} costs {int} credits is unavailable") do |name, cost|
  @redemption_item = MarketplaceItem.create!(
    tenant: @redemption_tenant,
    name: name,
    credit_cost: cost,
    required_tier: "free",
    listed: false
  )
end

When("I redeem the reward {string}") do |_name|
  visit marketplace_items_path
  click_button "Redeem reward"
end

When("I try to redeem the reward {string}") do |_name|
  visit marketplace_items_path
end

When("I redeem the reward {string} once") do |name|
  step('I redeem the reward "' + name + '"')
end

When("I submit the same redemption again") do
  page.driver.submit(
    :post,
    marketplace_item_redemption_path(@redemption_item),
    {}
  )
end

Then("the reward redemption should be confirmed") do
  expect(page).to have_content("Successfully redeemed")
end

Then("my credit balance should be {int}") do |balance|
  expect(@redemption_user.wallet.reload.balance).to eq(balance)
end

Then("my credit balance should remain {int}") do |balance|
  expect(@redemption_user.wallet.reload.balance).to eq(balance)
end

Then("I should see an insufficient credits message") do
  expect(page).to have_content("Not enough credits to redeem this reward.")
end

Then("I should see a reward unavailable message") do
  expect(page).to have_content("No marketplace items are currently available.")
end

Then("the reward should not be redeemed twice") do
  expect(
    MarketplaceRedemption.where(
      user: @redemption_user,
      marketplace_item: @redemption_item
    ).count
  ).to eq(1)

  expect(@redemption_user.wallet.reload.balance).to eq(40)
end
