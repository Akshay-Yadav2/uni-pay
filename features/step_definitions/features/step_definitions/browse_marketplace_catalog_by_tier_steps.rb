
# frozen_string_literal: true

Given("I am a signed-in marketplace member") do
  tenant = Tenant.create!(name: "NYU Tandon")

  @marketplace_user = User.create!(
    name: "Marketplace Student",
    email: "marketplace.student@nyu.edu",
    password: DEFAULT_TEST_PASSWORD,
    role: "student",
    tier: "free",
    tenant: tenant
  )

  visit login_path
  fill_in "NYU Email", with: @marketplace_user.email
  fill_in "Password", with: DEFAULT_TEST_PASSWORD
  click_button "Log in"

  expect(page).to have_content("Signed in successfully")
end

Given("the marketplace catalog contains listed items") do
  MarketplaceItem.create!(
    tenant: @marketplace_user.tenant,
    name: "NYU Hoodie",
    credit_cost: 100,
    required_tier: "free",
    listed: true
  )

  MarketplaceItem.create!(
    tenant: @marketplace_user.tenant,
    name: "VIP Backpack",
    credit_cost: 200,
    required_tier: "vip",
    listed: true
  )
end

When("I open the marketplace catalog") do
  visit marketplace_items_path
end

Then("I should see the listed marketplace items") do
  expect(page).to have_content("NYU Hoodie")
  expect(page).to have_content("VIP Backpack")
end

Then("each listed item should show its credit cost") do
  expect(page).to have_content("100 credits")
  expect(page).to have_content("200 credits")
end

Given("the catalog has no items for the selected tier") do
  MarketplaceItem.create!(
    tenant: @marketplace_user.tenant,
    name: "VIP Hoodie",
    credit_cost: 200,
    required_tier: "vip",
    listed: true
  )
end

When("I filter the marketplace catalog by that tier") do
  visit marketplace_items_path(tier: "free")
end

Then("I should see a no matching items message") do
  expect(page).to have_content(
    "No matching items found for the selected tier."
  )
end

Given("the catalog contains an item with no tier requirement") do
  MarketplaceItem.create!(
    tenant: @marketplace_user.tenant,
    name: "Campus Notebook",
    credit_cost: 25,
    required_tier: nil,
    listed: true
  )
end

Then("I should see that item in the catalog") do
  expect(page).to have_content("Campus Notebook")
end

Then("the item should not be shown as restricted to a higher tier") do
  within("#marketplace-catalog") do
    expect(page).to have_content("No membership tier required.")
    expect(page).to have_content("Eligible for your membership tier.")
    expect(page).not_to have_content("Restricted.")
  end
end
