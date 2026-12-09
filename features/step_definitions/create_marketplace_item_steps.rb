# frozen_string_literal: true

Given("I am signed in to the application") do
  @creation_tenant = Tenant.create!(name: "NYU Tandon")

  @creation_user = User.create!(
    name: "Marketplace Creator",
    email: "marketplace.creator@nyu.edu",
    password: DEFAULT_TEST_PASSWORD,
    role: "student",
    tier: "free",
    tenant: @creation_tenant
  )

  step("I am logged in to Uni Pay as \"#{@creation_user.email}\"")
end

Given("I am an authorized marketplace creator") do
  @creation_user.update!(role: "admin")
end

When("I submit a marketplace item with valid details") do
  @initial_item_count = MarketplaceItem.count

  visit new_marketplace_item_path

  fill_in "Item name", with: "NYU Hoodie"
  fill_in "Credit cost", with: 100
  select "Free", from: "Required tier"

  click_button "Create Item"
end

Then("the marketplace item should be created") do
  expect(MarketplaceItem.count).to eq(@initial_item_count + 1)

  item = MarketplaceItem.find_by!(
    name: "NYU Hoodie",
    tenant: @creation_tenant
  )

  expect(item.credit_cost).to eq(100)
  expect(item.required_tier).to eq("free")
end

Then("I should see a confirmation message") do
  expect(page).to have_content(
    "Marketplace item was successfully created."
  )

  expect(page).to have_current_path(marketplace_items_path)
end

When("I submit a marketplace item with a missing required field") do
  @initial_item_count = MarketplaceItem.count

  visit new_marketplace_item_path

  fill_in "Item name", with: ""
  fill_in "Credit cost", with: 100
  select "Free", from: "Required tier"

  click_button "Create Item"
end

Then("the marketplace item should not be created") do
  expect(MarketplaceItem.count).to eq(@initial_item_count)
end

Then("I should see a validation error") do
  expect(page).to have_content(
    "Please correct the following errors:"
  )

  expect(page).to have_content("Name can't be blank")
end

Given("I am signed in as a regular user") do
  @creation_user.update!(role: "student")
end

When("I try to access the create marketplace item form") do
  @initial_item_count = MarketplaceItem.count

  visit new_marketplace_item_path
end

Then("I should be denied access to the form") do
  expect(page).to have_current_path(root_path)
  expect(page).to have_content(AdminOnly::NOT_AUTHORIZED)
  expect(page).not_to have_button("Create Item")
end

Then("no marketplace item should be created") do
  expect(MarketplaceItem.count).to eq(@initial_item_count)
end

When("I submit a marketplace item with whitespace-only required details") do
  @initial_item_count = MarketplaceItem.count

  visit new_marketplace_item_path

  fill_in "Item name", with: "   "
  fill_in "Credit cost", with: 100
  select "Free", from: "Required tier"

  click_button "Create Item"
end
