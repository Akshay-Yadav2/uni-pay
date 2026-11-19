# frozen_string_literal: true

# Step definitions for features/paydrop_proximity_transfer.feature (ay3417).
#
# Shared steps (users, login, balances, "I press", "I should see") come from
# nyu_pay_shared_steps.rb; only PayDrop-specific steps live here.
#
# Page structure these steps expect (see docs/paydrop_proximity_transfer.md):
#   #paydrop-nearby     list of nearby users, one radio button per user
#   "Amount"            amount field, "Send with PayDrop" button
#   #paydrop-code       6-digit code shown on the recipient's PayDrop page
#   "PayDrop code"      code field on the sender's page, "Confirm transfer" button

PAYDROP_ORIGIN = { latitude: 40.729513, longitude: -73.996461 }.freeze # Washington Square
METERS_PER_DEGREE_LATITUDE = 111_320.0
PAYDROP_NEARBY_LIST = "#paydrop-nearby"

module PaydropStepHelpers
  # Records where a user's phone last reported its location to PayDrop.
  def place_on_paydrop(user, latitude:, longitude:)
    PaydropPresence.find_or_initialize_by(user: user).update!(
      latitude: latitude,
      longitude: longitude,
      last_seen_at: Time.current
    )
  end

  def start_paydrop(recipient_name, credits)
    visit paydrop_path
    within(PAYDROP_NEARBY_LIST) { choose recipient_name }
    fill_in "Amount", with: credits
    click_button "Send with PayDrop"
  end

  # Reads the confirmation code the way a real recipient would: by signing
  # in on a second browser session and looking at their PayDrop page.
  def paydrop_code_shown_to(email)
    code = nil
    using_session("paydrop-recipient-#{email}") do
      visit login_path
      fill_in "NYU Email", with: email
      fill_in "Password", with: DEFAULT_TEST_PASSWORD
      click_button "Log in"
      visit paydrop_path
      code = find("#paydrop-code").text.strip
    end
    code
  end

  def confirm_paydrop_with(code)
    fill_in "PayDrop code", with: code
    click_button "Confirm transfer"
  end

  def latest_paydrop_request
    PaydropRequest.order(:created_at).last
  end
end
World(PaydropStepHelpers)

# ---------- Proximity ----------

Given("{string} is {int} meters away from {string} on PayDrop") do |other_email, meters, anchor_email|
  anchor = nyu_pay_user(anchor_email)
  other = nyu_pay_user(other_email)

  # Put the anchor at a fixed point and the other user `meters` due north,
  # so the PayDrop distance check sees exactly the gap the scenario describes.
  place_on_paydrop(anchor, **PAYDROP_ORIGIN)
  place_on_paydrop(
    other,
    latitude: PAYDROP_ORIGIN[:latitude] + (meters / METERS_PER_DEGREE_LATITUDE),
    longitude: PAYDROP_ORIGIN[:longitude]
  )
end

Given("{string} has a verified phone number ending in {string}") do |email, last_four|
  nyu_pay_user(email).update!(phone_number: "+1555000#{last_four}", phone_verified_at: Time.current)
end

# ---------- Navigation and the nearby list ----------

When("I visit the PayDrop page") do
  visit paydrop_path
end

Then("I should see {string} in the PayDrop nearby list") do |name|
  within(PAYDROP_NEARBY_LIST) { expect(page).to have_content(name) }
end

Then("I should not see {string} in the PayDrop nearby list") do |name|
  within(PAYDROP_NEARBY_LIST) { expect(page).to have_no_content(name) }
end

Then("I should not see the PayDrop nearby list") do
  expect(page).to have_no_css(PAYDROP_NEARBY_LIST)
end

When("I choose {string} from the PayDrop nearby list") do |name|
  within(PAYDROP_NEARBY_LIST) { choose name }
end

When("I fill in the PayDrop amount with {string}") do |amount|
  fill_in "Amount", with: amount
end

# ---------- Starting and confirming a PayDrop ----------

Given("I have started a PayDrop of {int} credits to {string}") do |credits, recipient_name|
  start_paydrop(recipient_name, credits)
  expect(page).to have_content("Waiting for #{recipient_name} to confirm")
end

When("I enter the PayDrop code shown to {string}") do |email|
  fill_in "PayDrop code", with: paydrop_code_shown_to(email)
end

When("I fill in the PayDrop code with {string}") do |code|
  fill_in "PayDrop code", with: code
end

When("I enter the wrong PayDrop code {int} times") do |attempts|
  attempts.times { confirm_paydrop_with("000000") }
end

When("I send {int} credits to {string} with PayDrop and confirm with the correct code") do |credits, recipient_name|
  start_paydrop(recipient_name, credits)
  recipient = nyu_pay_user_by_name(recipient_name)
  confirm_paydrop_with(paydrop_code_shown_to(recipient.email))
end

Given("{int} minutes have passed since the PayDrop was started") do |minutes|
  travel minutes.minutes
end

# ---------- Persisted state ----------

Then("there should be no pending PayDrop transfers") do
  expect(PaydropRequest.where(status: "pending")).to be_empty
end

Then("the latest PayDrop transfer should have status {string}") do |status|
  expect(latest_paydrop_request.status).to eq(status)
end
