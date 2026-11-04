# frozen_string_literal: true

# Step definitions for features/admin_dispute_resolution.feature (ay3417).
#
# Shared steps (users, login, balances, "I fill in", "I press", "I should see",
# "I should not see a(n) ... button") come from nyu_pay_shared_steps.rb,
# web_steps.rb and upgrade_to_vip_steps.rb.
#
# Page structure these steps expect (see docs/admin_dispute_resolution.md):
#   "Reason" field and "Open dispute" button on the student's dispute form
#   #open-disputes      admin list of open disputes, one row per dispute
#   "Review"            link on each row to the dispute's review page
#   "Resolution note"   field, "Reverse transaction" / "Reject dispute" buttons

OPEN_DISPUTES_LIST = "#open-disputes"

module DisputeStepHelpers
  def transfer_ref(reference)
    Transfer.find_by!(reference: reference)
  end

  def dispute_on(reference)
    Dispute.where(transfer: transfer_ref(reference)).order(:created_at).last
  end
end
World(DisputeStepHelpers)

# ---------- Data setup ----------

Given("the following transfers exist:") do |table|
  table.hashes.each do |row|
    Transfer.create!(
      reference: row["reference"],
      sender: nyu_pay_user(row["sender"]),
      recipient: nyu_pay_user(row["recipient"]),
      amount: row["amount"].to_i,
      fee: 0,
      channel: "standard",
      status: row["status"],
      created_at: Time.zone.parse(row["created_at"])
    )
  end
end

Given("transfer {string} has an open dispute from {string} with reason {string}") do |reference, email, reason|
  Dispute.create!(
    transfer: transfer_ref(reference),
    opened_by: nyu_pay_user(email),
    reason: reason,
    status: "open"
  )
end

Given("transfer {string} has already been reversed") do |reference|
  transfer_ref(reference).update!(status: "reversed")
end

# ---------- Student actions ----------

When("I open a dispute on transfer {string} with reason {string}") do |reference, reason|
  visit new_transfer_dispute_path(transfer_ref(reference))
  fill_in "Reason", with: reason
  click_button "Open dispute"
end

When("I try to open the dispute page for transfer {string}") do |reference|
  visit new_transfer_dispute_path(transfer_ref(reference))
end

# ---------- Admin actions ----------

When("I visit the admin disputes page") do
  visit admin_disputes_path
end

When("I review the dispute for transfer {string}") do |reference|
  within(OPEN_DISPUTES_LIST) do
    find("tr", text: reference).click_link("Review")
  end
end

When("I visit the admin transfer page for {string}") do |reference|
  visit admin_transfer_path(transfer_ref(reference))
end

# ---------- What the admin sees ----------

Then("I should see {string} in the open disputes list") do |reference|
  within(OPEN_DISPUTES_LIST) { expect(page).to have_css("tr", text: reference) }
end

Then("I should not see {string} in the open disputes list") do |reference|
  visit admin_disputes_path
  within(OPEN_DISPUTES_LIST) { expect(page).to have_no_css("tr", text: reference) }
end

Then("I should not see the open disputes list") do
  expect(page).to have_no_css(OPEN_DISPUTES_LIST)
end

# ---------- Persisted state ----------

Then("transfer {string} should have an open dispute") do |reference|
  expect(Dispute.where(transfer: transfer_ref(reference), status: "open")).to exist
end

Then("transfer {string} should not have an open dispute") do |reference|
  expect(Dispute.where(transfer: transfer_ref(reference), status: "open")).not_to exist
end

Then("transfer {string} should have status {string}") do |reference, status|
  expect(transfer_ref(reference).reload.status).to eq(status)
end

Then("the dispute on transfer {string} should be {string}") do |reference, status|
  expect(dispute_on(reference).reload.status).to eq(status)
end

Then("the reversal of transfer {string} should be recorded in the audit log by {string}") do |reference, email|
  expect(
    AuditLog.where(
      event: "transaction.reversal",
      user: nyu_pay_user(email),
      record_type: "Transfer",
      record_id: transfer_ref(reference).id
    )
  ).to exist
end
