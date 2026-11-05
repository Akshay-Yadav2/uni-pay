# frozen_string_literal: true

# Step definitions for features/admin_audit_log_viewer.feature (ay3417).
#
# Shared steps (users, login, "I press", "I follow", "I should see",
# "I should see a(n) ... link", "I should not see a(n) ... button") come from
# nyu_pay_shared_steps.rb, wallet_steps.rb and upgrade_to_vip_steps.rb.
#
# Page structure these steps expect (see docs/admin_audit_log_viewer.md):
#   #audit-log-table    one <tbody> row per audit entry, newest first
#   "Event type", "User email", "From", "To"   filter fields, "Filter" button
#   "View"              link on each row to the entry's detail page
#   #audit-changes      table of attribute / old value / new value on that page
#   <nav>               the main navigation bar of the layout

AUDIT_LOG_TABLE = "#audit-log-table"
AUDIT_LOG_ROWS = "#{AUDIT_LOG_TABLE} tbody tr"

module AuditLogStepHelpers
  def create_audit_entry(email:, event:, record_type: "User", record_id: nil, source_ip: "10.0.0.1", created_at: Time.current)
    user = nyu_pay_user(email)
    AuditLog.create!(
      user: user,
      event: event,
      record_type: record_type,
      record_id: record_id || user.id,
      ip_address: source_ip,
      created_at: created_at
    )
  end

  # Position (0 = top) of the first table row that shows both the event and
  # the user's email, or nil when no row matches.
  def audit_row_position(event, email)
    all(AUDIT_LOG_ROWS).index { |row| row.text.include?(event) && row.text.include?(email) }
  end
end
World(AuditLogStepHelpers)

# ---------- Data setup ----------

Given("the following audit log entries exist:") do |table|
  table.hashes.each do |row|
    create_audit_entry(
      email: row["email"],
      event: row["event"],
      record_type: row["record_type"],
      record_id: row["record_id"].to_i,
      source_ip: row["source_ip"],
      created_at: Time.zone.parse(row["created_at"])
    )
  end
end

Given("the {string} audit entry recorded the change {string} from {string} to {string}") do |event, attribute, from, to|
  # Saved entries are read-only, so set up the recorded change directly in the table.
  AuditLog.where(event: event).update_all(audited_changes: { attribute => [ from, to ] })
end

Given("there are {int} additional {string} audit entries for {string}") do |count, event, email|
  count.times { |i| create_audit_entry(email: email, event: event, created_at: i.minutes.ago) }
end

# ---------- Navigation and filters ----------

When("I visit the admin audit log page") do
  visit admin_audit_logs_path
end

When("I select {string} from the audit log {string} filter") do |value, filter|
  select value, from: filter
end

When("I fill in the audit log {string} filter with {string}") do |filter, value|
  fill_in filter, with: value
end

When("I open the {string} audit log entry") do |event|
  find(AUDIT_LOG_ROWS, text: event, match: :first).click_link("View")
end

# ---------- The table ----------

Then("the audit log table should include {string} by {string}") do |event, email|
  expect(audit_row_position(event, email)).not_to be_nil,
    "expected a row for #{event} by #{email} in the audit log table"
end

Then("{string} by {string} should appear above {string} by {string}") do |event_a, email_a, event_b, email_b|
  above = audit_row_position(event_a, email_a)
  below = audit_row_position(event_b, email_b)
  expect(above).not_to be_nil
  expect(below).not_to be_nil
  expect(above).to be < below
end

Then("I should see {int} entry/entries in the audit log table") do |count|
  expect(page).to have_css(AUDIT_LOG_ROWS, count: count)
end

Then("I should see at least {int} entry/entries in the audit log table") do |count|
  expect(page).to have_css(AUDIT_LOG_ROWS, minimum: count)
end

Then("I should not see the audit log table") do
  expect(page).to have_no_css(AUDIT_LOG_TABLE)
end

Then("I should not see a(n) {string} link in the audit log table") do |link|
  within(AUDIT_LOG_TABLE) { expect(page).to have_no_link(link) }
end

# ---------- Entry detail and navigation ----------

Then("I should see the change {string} from {string} to {string}") do |attribute, from, to|
  within("#audit-changes") do
    expect(page).to have_css("tr", text: /#{Regexp.escape(attribute)}.*#{Regexp.escape(from)}.*#{Regexp.escape(to)}/)
  end
end

Then("I should not see a(n) {string} link in the navigation") do |link|
  within("nav") { expect(page).to have_no_link(link) }
end

# ---------- Audit trail of denied access ----------

Then("a(n) {string} audit entry should be recorded for {string}") do |event, email|
  expect(AuditLog.where(event: event, user: nyu_pay_user(email))).to exist
end
