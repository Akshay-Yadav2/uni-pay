# Step definitions for the merchant checkout terminal (scanning redemption tokens).
#
# Login, balances and the generic "I press" / "I fill in" / "I should see" steps live in
# nyu_pay_shared_steps.rb and web_steps.rb. Reuse them instead of redefining them,
# otherwise Cucumber raises "Ambiguous match" errors.

Given("the Uni Pay users all belong to the campus {string}") do |campus_name|
  tenant = Tenant.find_or_create_by!(name: campus_name)
  User.update_all(tenant_id: tenant.id)
end

Given("{string} is staff at the merchant {string}") do |email, merchant_name|
  user = nyu_pay_user(email)
  merchant = Merchant.find_or_create_by!(tenant: user.tenant, name: merchant_name)
  user.update!(merchant: merchant)
end

Given("{string} holds an unused redemption token {string} worth {int} credits") do |email, code, credits|
  RedemptionToken.create!(user: nyu_pay_user(email), code: code, amount: credits)
end

Given("{string} holds a redeemed redemption token {string} worth {int} credits") do |email, code, credits|
  RedemptionToken.create!(user: nyu_pay_user(email), code: code, amount: credits,
                          status: "redeemed", redeemed_at: 1.hour.ago)
end

When("I open the checkout terminal") do
  visit new_merchant_checkout_path
end

Then("the redemption token {string} should be marked as redeemed") do |code|
  expect(RedemptionToken.find_by!(code: code)).to be_redeemed
end

Then("the redemption token {string} should have been redeemed at {string}") do |code, merchant_name|
  expect(RedemptionToken.find_by!(code: code).merchant.name).to eq(merchant_name)
end

Then("the redemption token {string} should still be unused") do |code|
  expect(RedemptionToken.find_by!(code: code)).not_to be_redeemed
end
