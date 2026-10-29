Given("I am a signed-in event organizer") do
  @organizer = User.create!(email: 'organizer@example.com', password: 'password', role: 'organizer')
  visit new_user_session_path
  fill_in 'Email', with: @organizer.email
  fill_in 'Password', with: @organizer.password
  click_button 'Log in'
end

Given("I am on the new event page") do
  visit new_event_path
end

Then("I should be on the event show page") do
  expect(current_path).to match(%r{/events/\d+})
end

Then("I should see the {string} QR code") do |event_title|
  expect(page).to have_css("img.qr-code")
  expect(page).to have_content(event_title)
end
