# frozen_string_literal: true

# Step definitions for features/admin_dispute_resolution.feature
# Author: Akshay Yadav (ay3417)

def transfer_to(email)
  Transfer.where(recipient: nyu_pay_user(email)).order(:created_at).last ||
    raise("No transfer to #{email}")
end

def dispute_for_transfer_to(email)
  Dispute.where(transfer: transfer_to(email)).order(:created_at).last ||
    raise("No dispute for the transfer to #{email}")
end

def dispute_queue_row_for(sender_name)
  find("#dispute-queue tbody tr", text: sender_name)
end

# ---------- Setup ----------

Given("{string} sent {int} credits to {string} {int} days ago") do |sender_email, amount, recipient_email, days|
  Transfer.create!(
    sender: nyu_pay_user(sender_email),
    recipient: nyu_pay_user(recipient_email),
    amount: amount,
    fee: 0,
    channel: "standard",
    status: "completed",
    created_at: days.days.ago
  )
end

Given("{string} has an open dispute on the transfer to {string} with reason {string}") do |sender_email, recipient_email, reason|
  Dispute.create!(
    transfer: transfer_to(recipient_email),
    opened_by: nyu_pay_user(sender_email),
    reason: reason,
    status: "open"
  )
end

Given("{string} has a rejected dispute on the transfer to {string} with note {string}") do |sender_email, recipient_email, note|
  Dispute.create!(
    transfer: transfer_to(recipient_email),
    opened_by: nyu_pay_user(sender_email),
    reason: "Please reverse this transfer",
    status: "rejected",
    resolved_by: User.find_by!(role: "admin"),
    resolution_note: note,
    resolved_at: Time.current
  )
end

Given("the transfer to {string} has already been reversed") do |recipient_email|
  transfer_to(recipient_email).update!(status: "reversed")
end

# ---------- Student actions ----------

When("I dispute my transfer of {int} credits to {string}") do |amount, recipient_name|
  visit transfers_path
  row = find("#transaction-history tbody tr", text: recipient_name) { |r| r.has_content?(amount.to_s) }
  within(row) { click_link "Dispute" }
end

When("I fill in the dispute reason with {string}") do |reason|
  fill_in "Reason", with: reason
end

When("I try to open a dispute on the transfer from {string} to {string}") do |sender_email, recipient_email|
  transfer = Transfer.find_by!(sender: nyu_pay_user(sender_email), recipient: nyu_pay_user(recipient_email))
  visit new_transfer_dispute_path(transfer)
end

When("I view my dispute for the transfer to {string}") do |recipient_name|
  dispute = dispute_for_transfer_to(nyu_pay_user_by_name(recipient_name).email)
  visit dispute_path(dispute)
end

# ---------- Admin actions ----------

When("I visit the admin dispute queue") do
  visit admin_disputes_path
end

When("I press {string} for the dispute from {string}") do |button, sender_name|
  within(dispute_queue_row_for(sender_name)) { click_button button }
end

When("I fill in the resolution note for the dispute from {string} with {string}") do |sender_name, note|
  within(dispute_queue_row_for(sender_name)) { fill_in "Resolution note", with: note }
end

# ---------- Assertions ----------

Then("I should see {string} in the dispute queue") do |text|
  within("#dispute-queue") { expect(page).to have_content(text) }
end

Then("the dispute for the transfer to {string} should have status {string}") do |recipient_email, status|
  expect(dispute_for_transfer_to(recipient_email).reload.status).to eq(status)
end

Then("the transfer to {string} should have status {string}") do |recipient_email, status|
  expect(transfer_to(recipient_email).reload.status).to eq(status)
end

Then("a {string} audit log entry should exist for the transfer to {string}") do |event, recipient_email|
  transfer = transfer_to(recipient_email)
  expect(AuditLog.where(event: event, record_type: "Transfer", record_id: transfer.id)).to exist
end

Then("there should be no disputes") do
  expect(Dispute.count).to eq(0)
end
