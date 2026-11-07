# Step definitions for creating campus events.
#
# Login and the generic "I press" / "I fill in" / "I should see" steps live in
# nyu_pay_shared_steps.rb and web_steps.rb. Reuse them instead of redefining them,
# otherwise Cucumber raises "Ambiguous match" errors.

# Dates are computed relative to today so scenarios keep working whenever they run.
def event_time_field(offset_days)
  (Time.current + offset_days.days).strftime("%Y-%m-%dT18:00")
end

When("I open the new event page") do
  visit new_event_path
end

When("I fill in {string} with a date {int} days from now") do |field, days|
  fill_in field, with: event_time_field(days)
end
