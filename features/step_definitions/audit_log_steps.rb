# frozen_string_literal: true

# Step definitions for features/admin_audit_log_viewer.feature
# Author: Akshay Yadav (ay3417)

AUDIT_LOG_TABLE = "#audit-log-table"

def audit_log_rows
  all("#{AUDIT_LOG_TABLE} tbody tr")
end

def audit_log_row_index(event, email)
  audit_log_rows.index { |row| row.has_content?(event) && row.has_content?(email) }
end

# ---------- Setup ----------

Given("the following audit log entries exist:") do |table|
  table.hashes.each do |row|
    AuditLog.create!(
      user: nyu_pay_user(row["email"]),
      event: row["event"],
      record_type: row["record_type"],
      record_id: row["record_id"].to_i,
      source_ip: row["source_ip"],
      audited_changes: {},
      created_at: Time.zone.parse(row["created_at"])
    )
  end
end

Given("the {string} audit entry recorded the change {string} from {string} to {string}") do |event, field, old_value, new_value|
  entry = AuditLog.find_by!(event: event)
  # AuditLog is append-only in the app, so seed the change directly in the test DB.
  entry.update_column(:audited_changes, { field => [old_value, new_value] })
end

Given("there are {int} additional {string} audit entries for {string}") do |count, event, email|
  user = nyu_pay_user(email)
  count.times do |i|
    AuditLog.create!(
      user: user,
      event: event,
      record_type: "User",
      record_id: user.id,
      source_ip: "10.0.1.#{i % 255}",
      audited_changes: {},
      created_at: 1.hour.ago - i.minutes
    )
  end
end

# ---------- Actions ----------

When("I visit the admin audit log page") do
  visit admin_audit_logs_path
end

When("I select {string} from the audit log {string} filter") do |value, filter|
  within("#audit-log-filters") { select value, from: filter }
end

When("I fill in the audit log {string} filter with {string}") do |filter, value|
  within("#audit-log-filters") { fill_in filter, with: value }
end

When("I open the {string} audit log entry") do |event|
  row = audit_log_rows.find { |r| r.has_content?(event) }
  raise "No audit log row for #{event}" unless row

  within(row) { click_link "View" }
end

# ---------- Assertions ----------

Then("I should see {int} entry/entries in the audit log table") do |count|
  expect(page).to have_css("#{AUDIT_LOG_TABLE} tbody tr", count: count)
end

Then("I should see at least {int} entry/entries in the audit log table") do |count|
  expect(page).to have_css("#{AUDIT_LOG_TABLE} tbody tr", minimum: count)
end

Then("the audit log table should include {string} by {string}") do |event, email|
  expect(audit_log_row_index(event, email)).not_to be_nil
end

Then("{string} by {string} should appear above {string} by {string}") do |event_a, email_a, event_b, email_b|
  first = audit_log_row_index(event_a, email_a)
  second = audit_log_row_index(event_b, email_b)
  expect(first).not_to be_nil
  expect(second).not_to be_nil
  expect(first).to be < second
end

Then("I should see the change {string} from {string} to {string}") do |field, old_value, new_value|
  within("#audit-log-changes") do
    expect(page).to have_css("tr", text: /#{Regexp.escape(field)}.*#{Regexp.escape(old_value)}.*#{Regexp.escape(new_value)}/)
  end
end

Then("I should not see the audit log table") do
  expect(page).not_to have_css(AUDIT_LOG_TABLE)
end

Then("an {string} audit entry should be recorded for {string}") do |event, email|
  expect(AuditLog.where(event: event, user: nyu_pay_user(email))).to exist
end

Then("I should not see an {string} link in the navigation") do |link|
  within("nav") { expect(page).not_to have_link(link) }
end

Then("I should not see an {string} link in the audit log table") do |link|
  within(AUDIT_LOG_TABLE) { expect(page).not_to have_link(link) }
end
