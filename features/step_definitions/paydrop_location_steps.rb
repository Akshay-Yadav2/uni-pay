# Real-browser PayDrop steps: each student is a separate headless Chrome session whose
# GPS position the scenario sets, so the page's location sharing runs for real.

module PaydropLocationHelpers
  def app_origin
    uri = URI(current_url)
    "#{uri.scheme}://#{uri.host}:#{uri.port}"
  end

  # Says whether this browser may share its location, the way a student answers Chrome's prompt.
  def set_location_permission(setting)
    page.driver.browser.execute_cdp("Browser.setPermission", origin: app_origin,
                                                              permission: { name: "geolocation" }, setting: setting)
  end

  def log_in_on_this_phone(email)
    visit login_path
    fill_in "NYU Email", with: email
    fill_in "Password", with: DEFAULT_TEST_PASSWORD
    click_button "Log in"
    # Wait for the redirect to finish before reading the page: reading it mid-navigation
    # makes Chrome fail with "Node with given id does not belong to the document".
    expect(page).to have_current_path(dashboard_path, wait: 15)
    expect(page).to have_content("Signed in successfully")
  end

  def open_paydrop_as(email, meters_north:)
    log_in_on_this_phone(email)
    set_location_permission("granted")
    page.driver.browser.execute_cdp("Emulation.setGeolocationOverride",
                                    latitude: PAYDROP_ORIGIN[:latitude] + (meters_north / METERS_PER_DEGREE_LATITUDE),
                                    longitude: PAYDROP_ORIGIN[:longitude], accuracy: 5)
    visit paydrop_path
  end

  def session_for(email)
    "paydrop-phone-#{email}"
  end
end
World(PaydropLocationHelpers)

Given("{string} has PayDrop open on their phone") do |email|
  using_session(session_for(email)) { open_paydrop_as(email, meters_north: 0) }
end

Given("{string} has PayDrop open on their phone {int} meters away") do |email, meters|
  using_session(session_for(email)) { open_paydrop_as(email, meters_north: meters) }
end

Given("{string} has PayDrop open on their phone with location blocked") do |email|
  using_session(session_for(email)) do
    log_in_on_this_phone(email)
    set_location_permission("denied") # as if the student pressed "Don't allow"
    visit paydrop_path
  end
end

Then("{string} should see {string} in their PayDrop nearby list") do |email, name|
  using_session(session_for(email)) { expect(find(PAYDROP_NEARBY_LIST)).to have_content(name, wait: 15) }
end

Then("{string} should not see {string} in their PayDrop nearby list") do |email, name|
  using_session(session_for(email)) do
    expect(page).to have_content("Looking for Uni Pay users near you", wait: 15)
    expect(find(PAYDROP_NEARBY_LIST)).to have_no_content(name, wait: 6)
  end
end

When("{string} sends {int} credits to {string} with PayDrop") do |email, credits, name|
  using_session(session_for(email)) do
    # Each friend is a see-through radio button laid over a styled card, so tap the button.
    within(PAYDROP_NEARBY_LIST) { find(:radio_button, name, visible: :all).click }
    fill_in "Amount", with: credits
    click_button "Send with PayDrop"
  end
end

Then("{string} should see a PayDrop code on their phone without reloading") do |email|
  using_session(session_for(email)) do
    @paydrop_code = find("#paydrop-code", wait: 15).text.strip
    expect(@paydrop_code).to match(/\A\d{6}\z/)
  end
end

When("{string} confirms the PayDrop with that code") do |email|
  using_session(session_for(email)) { confirm_paydrop_with(@paydrop_code) }
end

Then("{string} should see {string} on their phone") do |email, text|
  using_session(session_for(email)) { expect(page).to have_content(text, wait: 15) }
end

Then("{string} should be taken to their dashboard") do |email|
  using_session(session_for(email)) { expect(page).to have_current_path(dashboard_path, wait: 15) }
end

Given("{string} has started a PayDrop of {int} credits to {string}") do |sender, credits, recipient|
  PaydropRequest.create!(sender: User.find_by!(email: sender), recipient: User.find_by!(email: recipient), amount: credits)
end

When("the PayDrop to {string} is confirmed") do |recipient|
  paydrop = PaydropRequest.incoming_for(User.find_by!(email: recipient))
  expect(paydrop.confirm!(paydrop.code)).to eq(:completed)
end
