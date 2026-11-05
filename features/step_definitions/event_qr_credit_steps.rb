# Step definitions for features/event_qr_credits.feature
# Sign-in steps come from wallet_steps.rb; "I press", "I should see" and
# "I should not see" come from nyu_pay_shared_steps.rb; "my wallet balance should be"
# comes from receipt_steps.rb.

Given("a campus event {string} worth {int} credits with check-in open") do |title, credits|
  Event.create!(title: title, event_date: 1.hour.ago, credit_amount: credits,
                checkin_closes_at: 3.hours.from_now)
end

Given("a campus event {string} worth {int} credits whose check-in has closed") do |title, credits|
  Event.create!(title: title, event_date: 2.days.ago, credit_amount: credits,
                checkin_closes_at: 1.day.ago)
end

Given("I have already checked in to {string}") do |title|
  EventCheckin.create!(user: @user, event: Event.find_by!(title: title))
end

When("I scan the QR code for {string}") do |title|
  visit checkin_path(Event.find_by!(title: title).checkin_token)
end

When("I scan a QR code with the code {string}") do |code|
  visit checkin_path(code)
end

Then("my wallet should have a ledger entry {string} for {int} credits") do |description, credits|
  entry = @user.wallet.reload.ledger_entries.find_by!(description: description)
  expect(entry.amount).to eq(credits)
  expect(entry.entry_type).to eq("event_credit")
end
