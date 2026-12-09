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
  expect(page).to have_css("dialog.reward-popup[open]", text: "You have redeemed")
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

def redemption_confirmation_email
  FakeSendgrid.mails.reverse.find { |mail| mail.subject.start_with?("You redeemed") }
end

Then("a redemption confirmation email for {string} should be sent to my email address") do |name|
  mails = FakeSendgrid.mails.select { |mail| mail.subject == "You redeemed #{name} on Uni Pay" }
  expect(mails.size).to eq(1)
  expect(mails.first.to).to eq(@redemption_user.email)
end

Then("that email should show a QR code for my reward") do
  html = Nokogiri::HTML(redemption_confirmation_email.body)
  qr_src = html.at_css("img[alt='QR code for your reward']")["src"]
  pass_href = html.css("a").find { |a| a.text.include?("Open your reward pass") }["href"]

  # The QR image is drawn from the same reward pass that the link opens.
  expect(qr_src).to eq("#{pass_href}/qr")
  visit URI(qr_src).request_uri
  expect(page.response_headers["Content-Type"]).to start_with("image/png")
end

When("I open the reward pass link in that email") do
  html = Nokogiri::HTML(redemption_confirmation_email.body)
  pass_href = html.css("a").find { |a| a.text.include?("Open your reward pass") }["href"]
  visit URI(pass_href).request_uri
end

Then("I should see a valid reward pass for {string}") do |name|
  expect(page).to have_content("Valid reward")
  expect(page).to have_content(name)
  expect(page).to have_content(@redemption_user.name)
end

Then("I should see a popup saying {string}") do |message|
  expect(page).to have_css("dialog.reward-popup[open]", text: message, visible: :visible)
end

Then("the QR code should be hidden") do
  expect(page).to have_no_css("dialog.reward-popup img.reward-qr-image", visible: :visible)
end

When("I click {string} in the popup") do |label|
  within("dialog.reward-popup") { find("summary, button", text: label, match: :first).click }
end

Then("I should see the QR code for my reward") do
  qr = find("dialog.reward-popup img.reward-qr-image", visible: :visible)
  token = URI(qr[:src]).path.split("/")[-2]
  expect(MarketplaceRedemption.find_by_pass_token(token)).to eq(MarketplaceRedemption.find_by!(user: @redemption_user))
  # The image really loaded: a broken image has no natural width.
  expect(page.evaluate_script("arguments[0].naturalWidth", qr)).to be > 0
end

Then("the popup should be closed") do
  expect(page).to have_no_css("dialog.reward-popup", visible: :visible)
end

Then("the reward {string} should be marked as redeemed with its QR code") do |name|
  visit marketplace_items_path
  card = find("li.item-card", text: name)
  expect(card).to have_css(".item-redeemed", text: "Redeemed")
  expect(card).to have_no_button("Redeem reward")
  expect(card).to have_css("details.reward-qr img.reward-qr-image", visible: :all)
end

When("I open my receipts") do
  visit receipts_path
end

Then("my receipts should list {string} for {int} credits with its QR code") do |name, credits|
  row = find("table.receipts-table tbody tr", text: name)
  expect(row).to have_content("#{credits} credits")
  pass = MarketplaceRedemption.find_by!(user: @redemption_user, marketplace_item: @redemption_item).pass_token
  expect(row).to have_css(%(img.reward-qr-image[src="#{reward_pass_qr_path(token: pass)}"]), visible: :all)
end
