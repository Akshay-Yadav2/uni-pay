# Steps for features/17_sendgrid_transaction_receipts.feature

Given('a tenant {string} in the {string} time zone') do |name, zone|
  @tenant = Tenant.create!(name: name, time_zone: zone)
end

Given('I am a signed-in student with {int} credits and a confirmed email address') do |balance|
  @user = User.create!(
    tenant: @tenant,
    name: 'Riyansh Sachdev',
    email: 'rs10248@nyu.edu',
    password: 'password',
    email_confirmed_at: Time.current
  )
  @user.wallet.update!(balance: balance)

  visit new_user_session_path
  fill_in 'Email', with: @user.email
  fill_in 'Password', with: 'password'
  click_button 'Log in'
end

Given('a merchant {string} exists in my tenant') do |name|
  @merchant = Merchant.create!(tenant: @tenant, name: name)
end

Given('my email address is not confirmed') do
  @user.update!(email_confirmed_at: nil)
end

Given('the SendGrid API is returning a {int} error') do |status|
  FakeSendgrid.failing_with = status
end

Given('I am on the wallet page') do
  visit wallet_path
end

Given('I am on the receipts page') do
  visit receipts_path
end

Given('I have a completed redemption of {int} credits at {string}') do |amount, merchant|
  @transaction = Transaction.create!(
    user: @user,
    merchant: Merchant.find_by!(name: merchant),
    kind: 'redemption',
    amount: amount,
    status: 'completed'
  )
end

Given('I have a completed redemption of {int} credits at {string} whose receipt failed') do |amount, merchant|
  step "I have a completed redemption of #{amount} credits at \"#{merchant}\""
  Receipt.create!(
    payment_transaction: @transaction,
    recipient_email: @user.email,
    status: 'failed',
    error_message: 'HTTP 502 from SendGrid'
  )
end

Given('another student has a completed redemption of {int} credits at {string}') do |amount, merchant|
  other = User.create!(
    tenant: @tenant,
    name: 'Akshay Yadav',
    email: 'ay3417@nyu.edu',
    password: 'password'
  )
  @other_transaction = Transaction.create!(
    user: other,
    merchant: Merchant.find_by!(name: merchant),
    kind: 'redemption',
    amount: amount,
    status: 'completed'
  )
end

Given('I have already re-sent that receipt {int} times today') do |count|
  Receipt.create!(
    payment_transaction: @transaction,
    recipient_email: @user.email,
    status: 'sent',
    resend_count: count,
    sent_at: Time.current
  )
end

When('I redeem {int} credits at {string}') do |amount, merchant|
  click_link "Redeem at #{merchant}"
  fill_in 'Amount', with: amount
  click_button 'Redeem'
  perform_enqueued_jobs if respond_to?(:perform_enqueued_jobs)
end

When('I request a receipt for that transaction') do
  page.driver.post(transaction_receipts_path(@other_transaction))
end

Then('{int} receipt email should have been sent to my email address') do |count|
  expect(FakeSendgrid.mails.count { |m| m.to == @user.email }).to eq(count)
end

Then('no receipt email should have been sent') do
  expect(FakeSendgrid.mails).to be_empty
end

Then('my wallet balance should be {int} credits') do |balance|
  expect(@user.wallet.reload.balance).to eq(balance)
end

Then('the receipt subject should be {string}') do |subject|
  expect(FakeSendgrid.mails.last.subject).to eq(subject)
end

Then('the receipt should show the counterparty {string}') do |name|
  expect(FakeSendgrid.mails.last.body).to include(name)
end

Then('the receipt should show the transaction reference') do
  expect(FakeSendgrid.mails.last.body).to include(Transaction.last.reference)
end

Then('the receipt should be marked {string}') do |status|
  expect(Receipt.last.reload.status).to eq(status)
end

Then('the receipt error should mention {string}') do |text|
  expect(Receipt.last.error_message).to include(text)
end

Then('the transaction should still be {string}') do |status|
  transaction = @transaction || Transaction.last
  expect(transaction.reload.status).to eq(status)
end

Then('I should see a {string} error') do |_kind|
  expect(page.status_code).to eq(404)
end
