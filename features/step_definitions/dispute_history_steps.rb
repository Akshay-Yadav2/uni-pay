# Step definitions for features/dispute_history.feature (rs10248).
# Users, transfers, login and the open-dispute steps come from
# admin_dispute_steps.rb and nyu_pay_shared_steps.rb.

DISPUTE_HISTORY_LIST = "#dispute-history"

Given("transfer {string} had a dispute from {string} rejected by {string} with note {string}") do |reference, email, staff, note|
  Dispute.create!(transfer: transfer_ref(reference), opened_by: nyu_pay_user(email), reason: "Please check this")
         .reject!(admin: nyu_pay_user(staff), note: note)
end

Then("the dispute history should show {string} as {string} by {string} with note {string}") do |reference, outcome, staff, note|
  visit admin_disputes_path
  within(DISPUTE_HISTORY_LIST) do
    expect(page).to have_css("tr", text: reference)
    row = find("tr", text: reference)
    expect(row).to have_text(outcome)
    expect(row).to have_text(staff)
    expect(row).to have_text(note)
  end
end

When("I view the decided dispute for transfer {string}") do |reference|
  within(DISPUTE_HISTORY_LIST) do
    within(find("tr", text: reference)) { click_link "View" }
  end
end
