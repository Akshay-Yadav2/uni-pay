# Step definitions for the merchant income metrics dashboard.
#
# Login, balances and the generic "I press" / "I fill in" / "I follow" / "I should see"
# steps live in nyu_pay_shared_steps.rb and web_steps.rb; the "staff at the merchant"
# steps live in merchant_checkout_steps.rb. Reuse them instead of redefining them.

# Turns "today", "yesterday", "3 days ago" (or an ISO date) into a Date, so scenarios
# keep working no matter what day they are run on.
def relative_date(phrase)
  case phrase
  when "today" then Date.current
  when "yesterday" then Date.current - 1
  when /\A(\d+) days ago\z/ then Date.current - Regexp.last_match(1).to_i
  else Date.iso8601(phrase)
  end
end

def record_sale(merchant_name, credits, email, status:, on:)
  student = nyu_pay_user(email)
  merchant = Merchant.find_or_create_by!(tenant: student.tenant, name: merchant_name)
  Transaction.create!(
    user: student, merchant: merchant, kind: "redemption", amount: credits, status: status,
    created_at: relative_date(on).in_time_zone.change(hour: 12)
  )
end

Given("{string} has a completed sale of {int} credits to {string} on {string}") do |merchant_name, credits, email, day|
  record_sale(merchant_name, credits, email, status: "completed", on: day)
end

Given("{string} has a pending sale of {int} credits to {string} on {string}") do |merchant_name, credits, email, day|
  record_sale(merchant_name, credits, email, status: "pending", on: day)
end

When("I filter the metrics from {string} to {string}") do |from, to|
  fill_in "Start Date", with: relative_date(from).iso8601
  fill_in "End Date", with: relative_date(to).iso8601
  click_button "Filter"
end
