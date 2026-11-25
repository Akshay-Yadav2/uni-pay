# Steps for features/18_sendgrid_delivery_status_webhooks.feature

def webhook_merchant
  Merchant.find_or_create_by!(tenant: @tenant, name: 'Tandon Cafe')
end

Given('a tenant {string}') do |name|
  @tenant = Tenant.create!(name: name)
end

Given('a student {string} with the email {string}') do |name, email|
  @user = User.create!(
    tenant: @tenant,
    name: name,
    email: email,
    password: 'password',
    email_confirmed_at: Time.current
  )
end

Given('a sent receipt with the SendGrid message id {string} for that student') do |message_id|
  transaction = Transaction.create!(
    user: @user,
    merchant: webhook_merchant,
    kind: 'redemption',
    amount: 50,
    status: 'completed'
  )
  Receipt.create!(
    payment_transaction: transaction,
    recipient_email: @user.email,
    status: 'sent',
    provider_message_id: message_id,
    sent_at: Time.current
  )
end

Given('the address {string} is already suppressed') do |address|
  SuppressedEmail.create!(address: address, reason: 'bounce', suppressed_at: Time.current)
end

When('SendGrid posts a signed {string} event for {string}') do |event_type, message_id|
  post_sendgrid_events([ sendgrid_event(message_id, event_type) ])
end

When('SendGrid posts a signed {string} event for {string} with reason {string}') do |event_type, message_id, reason|
  post_sendgrid_events([ sendgrid_event(message_id, event_type, reason: reason) ])
end

When('SendGrid posts a signed {string} event for {string} timestamped {int} minutes ago') do |event_type, message_id, minutes|
  post_sendgrid_events(
    [ sendgrid_event(message_id, event_type) ],
    timestamp: minutes.minutes.ago
  )
end

When('SendGrid posts a signed batch with a {string} event for {string} and a {string} event for {string}') do |first_type, first_id, second_type, second_id|
  post_sendgrid_events([
    sendgrid_event(first_id, first_type),
    sendgrid_event(second_id, second_type)
  ])
end

When('an unsigned {string} event is posted for {string}') do |event_type, message_id|
  post_sendgrid_events([ sendgrid_event(message_id, event_type) ], signed: false)
end

When('a {string} event for {string} is posted with the signature {string}') do |event_type, message_id, signature|
  post_sendgrid_events([ sendgrid_event(message_id, event_type) ], signature: signature)
end

When('a receipt email is delivered for that student') do
  transaction = Transaction.create!(user: @user, merchant: webhook_merchant, kind: 'redemption', amount: 25, status: 'completed')
  receipt = Receipt.create!(payment_transaction: transaction, recipient_email: @user.email)
  DeliverReceiptJob.perform_now(receipt.id)
end

Then('the response status should be {int}') do |status|
  expect(page.driver.response.status).to eq(status)
end

Then('the receipt for {string} should have delivery status {string}') do |message_id, status|
  receipt = Receipt.find_by!(provider_message_id: message_id)
  expect(receipt.reload.delivery_status).to eq(status)
end

Then('a delivery event should be recorded for {string}') do |message_id|
  expect(DeliveryEvent.where(provider_message_id: message_id)).to exist
end

Then('no delivery event should be recorded') do
  expect(DeliveryEvent.count).to eq(0)
end

Then('the address {string} should be suppressed') do |address|
  expect(SuppressedEmail.where(address: address)).to exist
end

Then('I should see {string} on the wallet page') do |text|
  visit new_user_session_path
  fill_in 'Email', with: @user.email
  fill_in 'Password', with: 'password'
  click_button 'Log in'

  visit wallet_path
  expect(page).to have_content(text)
end

Then('that student should see {string} on the receipts page') do |text|
  visit new_user_session_path
  fill_in 'Email', with: @user.email
  fill_in 'Password', with: 'password'
  click_button 'Log in'

  visit receipts_path
  expect(page).to have_content(text)
end

Then('no receipt should have changed') do
  expect(Receipt.where.not(delivery_status: 'unknown')).to be_empty
end

Then('the audit log should record a rejected webhook post') do
  expect(AuditLog.where(event: 'sendgrid_webhook_rejected')).to exist
end

Then('the newest receipt should be marked {string}') do |status|
  expect(Receipt.order(:created_at).last.status).to eq(status)
end

Then('the newest receipt error should mention {string}') do |text|
  expect(Receipt.order(:created_at).last.error_message).to include(text)
end
