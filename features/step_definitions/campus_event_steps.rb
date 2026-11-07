# Step definitions for creating campus events.
#
# Login and the generic "I press" / "I fill in" / "I should see" steps live in
# nyu_pay_shared_steps.rb and web_steps.rb. Reuse them instead of redefining them,
# otherwise Cucumber raises "Ambiguous match" errors.

# Dates are computed relative to today so scenarios keep working whenever they run.
def event_time_field(offset_days)
  (Time.current + offset_days.days).strftime("%Y-%m-%dT18:00")
end

Given("everyone in NYU Pay studies at the campus {string}") do |campus_name|
  tenant = Tenant.find_or_create_by!(name: campus_name)
  User.update_all(tenant_id: tenant.id)
end

When("I open the new event page") do
  visit new_event_path
end

When("I fill in {string} with a date {int} days from now") do |field, days|
  fill_in field, with: event_time_field(days)
end

When("I fill in {string} with a date {int} days ago") do |field, days|
  fill_in field, with: event_time_field(-days)
end

Then("no event should have been created") do
  expect(Event.count).to eq(0)
end

When("I create an event titled {string} that starts {int} days from now") do |title, days|
  visit new_event_path
  fill_in "Title", with: title
  fill_in "Event Date", with: event_time_field(days)
  click_button "Create Event"
end

Then("I should see the {string} QR code") do |title|
  expect(page).to have_css("img.qr-code[alt='QR code for #{title}']")
end

Then("I should see the check-in link for {string}") do |title|
  event = Event.find_by!(title: title)
  expect(page).to have_content("/checkin/#{event.checkin_token}")
end

Then("the events {string} and {string} should have different check-in links") do |first_title, second_title|
  first = Event.find_by!(title: first_title)
  second = Event.find_by!(title: second_title)

  expect(first.checkin_token).not_to eq(second.checkin_token)
  expect(page).to have_content("/checkin/#{second.checkin_token}")
  expect(page).not_to have_content("/checkin/#{first.checkin_token}")
end
