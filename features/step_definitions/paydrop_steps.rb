# frozen_string_literal: true

# Step definitions for features/paydrop_proximity_transfer.feature
# Author: Akshay Yadav (ay3417)

World(ActiveSupport::Testing::TimeHelpers)
After { travel_back }

# NYU Tandon (370 Jay St) used as the reference point for PayDrop locations.
PAYDROP_BASE_LAT = 40.6942
PAYDROP_BASE_LNG = -73.9866
METERS_PER_DEGREE_LAT = 111_111.0

def paydrop_place_user(user, meters_north:)
  presence = PaydropPresence.find_or_initialize_by(user: user)
  presence.update!(
    latitude: PAYDROP_BASE_LAT + (meters_north / METERS_PER_DEGREE_LAT),
    longitude: PAYDROP_BASE_LNG,
    last_seen_at: Time.current
  )
end

def paydrop_start(recipient_name, amount)
  visit new_paydrop_path
  within("#paydrop-nearby-list") { choose recipient_name }
  fill_in "Amount", with: amount.to_s
  click_button "Send with PayDrop"
end

# The code is only shown on the recipient's screen, so we open a second
# browser session as the recipient and read it from their page.
def paydrop_code_shown_to(email)
  code = nil
  using_session("paydrop-recipient-#{email}") do
    visit login_path
    fill_in "NYU Email", with: email
    fill_in "Password", with: DEFAULT_TEST_PASSWORD
    click_button "Log in"
    visit received_paydrops_path
    code = find("#paydrop-code").text.strip
  end
  code
end

def latest_paydrop
  Transfer.where(channel: "paydrop").order(:created_at).last
end

# ---------- Setup ----------

Given("{string} is {int} meters away from {string} on PayDrop") do |other_email, meters, my_email|
  paydrop_place_user(nyu_pay_user(my_email), meters_north: 0)
  paydrop_place_user(nyu_pay_user(other_email), meters_north: meters)
end

Given("{string} has already sent {int} credits today") do |email, credits|
  sender = nyu_pay_user(email)
  recipient = User.where.not(id: sender.id).first
  Transfer.create!(
    sender: sender,
    recipient: recipient,
    amount: credits,
    fee: 0,
    channel: "standard",
    status: "completed"
  )
end

Given("I have started a PayDrop of {int} credits to {string}") do |amount, recipient_name|
  paydrop_start(recipient_name, amount)
  expect(page).to have_content("Waiting for #{recipient_name} to confirm")
end

Given("{int} minutes have passed since the PayDrop was started") do |minutes|
  travel minutes.minutes
end

# ---------- Actions ----------

When("I visit the PayDrop page") do
  visit new_paydrop_path
end

When("I choose {string} from the PayDrop nearby list") do |name|
  within("#paydrop-nearby-list") { choose name }
end

When("I fill in the PayDrop amount with {string}") do |amount|
  fill_in "Amount", with: amount
end

When("I enter the PayDrop code shown to {string}") do |email|
  @paydrop_code = paydrop_code_shown_to(email)
  fill_in "PayDrop code", with: @paydrop_code
end

When("I fill in the PayDrop code with {string}") do |code|
  fill_in "PayDrop code", with: code
end

When("I enter the wrong PayDrop code {int} times") do |attempts|
  attempts.times do
    fill_in "PayDrop code", with: "000000"
    click_button "Confirm transfer"
  end
end

When("I send {int} credits to {string} with PayDrop and confirm with the correct code") do |amount, recipient_name|
  paydrop_start(recipient_name, amount)
  recipient = nyu_pay_user_by_name(recipient_name)
  fill_in "PayDrop code", with: paydrop_code_shown_to(recipient.email)
  click_button "Confirm transfer"
end

# ---------- Assertions ----------

Then("I should see {string} in the PayDrop nearby list") do |name|
  within("#paydrop-nearby-list") do
    expect(page).to have_content(name)
  end
end

Then("I should not see {string} in the PayDrop nearby list") do |name|
  expect(page).not_to have_css("#paydrop-nearby-list", text: name)
end

Then("I should not see the PayDrop nearby list") do
  expect(page).not_to have_css("#paydrop-nearby-list")
end

Then("there should be no pending PayDrop transfers") do
  expect(Transfer.where(channel: "paydrop", status: "pending").count).to eq(0)
end

Then("the latest PayDrop transfer should have status {string}") do |status|
  expect(latest_paydrop.status).to eq(status)
end
