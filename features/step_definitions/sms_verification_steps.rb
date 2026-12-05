# Steps for features/16_sms_verification_high_value_transfers.feature

Given('a tenant {string} with an SMS verification threshold of {int} credits') do |name, threshold|
  @tenant = Tenant.create!(name: name, sms_verification_threshold: threshold)
end

Given('I am a signed-in VIP student with {int} credits and a verified phone number') do |balance|
  SystemParameter.find_or_initialize_by(key: 'vip_daily_transfer_limit').update!(value: 1000)
  @user = User.create!(
    tenant: @tenant,
    tier: 'vip',
    email: 'rs10248@nyu.edu',
    password: 'password',
    phone_number: '+12125551234',
    phone_verified_at: Time.current
  )
  Wallet.create!(user: @user, balance: balance)

  visit new_user_session_path
  fill_in 'Email', with: @user.email
  fill_in 'Password', with: 'password'
  click_button 'Log in'
end

Given('a student {string} exists in my tenant') do |name|
  @recipient = User.create!(
    tenant: @tenant,
    name: name,
    email: "#{name.split.first.downcase}@nyu.edu",
    password: 'password'
  )
end

Given('my phone number is not verified') do
  @user.update!(phone_verified_at: nil)
end

Given('the Twilio API is returning an error') do
  FakeTwilio.failing = true
end

Given('I am on the new transfer page') do
  visit new_transfer_path
end

Given('I have a transfer of {int} credits to {string} awaiting SMS verification') do |amount, name|
  recipient = User.find_by!(name: name)
  @transfer = Transfer.create!(
    sender: @user,
    recipient: recipient,
    amount: amount,
    status: 'pending_verification'
  )
  Twilio::VerificationSender.new(@transfer).call
end

Given('I am on the SMS verification page for that transfer') do
  visit verify_transfer_path(@transfer)
end

Given('the verification code was sent {int} minutes ago') do |minutes|
  @transfer.sms_verification.update!(expires_at: minutes.minutes.ago)
end

Given('the last code was sent {int} minutes ago') do |minutes|
  @transfer.sms_verification.update!(created_at: minutes.minutes.ago)
end

When('I fill in {string} with the code from the SMS') do |field|
  fill_in field, with: FakeTwilio.last_code
end

When('I submit an incorrect verification code {int} times') do |times|
  times.times do
    fill_in 'Verification code', with: '000000'
    click_button 'Verify'
  end
end

Then('{int} SMS should have been sent to my phone number') do |count|
  sent = FakeTwilio.messages.select { |m| m.to == @user.phone_number }
  expect(sent.size).to eq(count)
end

Then('I should see a(n) {string} button') do |label|
  expect(page).to have_button(label)
end

Then('no SMS should have been sent') do
  expect(FakeTwilio.messages).to be_empty
end

Then('my balance should be {int} credits') do |balance|
  expect(@user.wallet.reload.balance).to eq(balance)
end

Then('{string} should have {int} credits') do |name, balance|
  expect(User.find_by!(name: name).wallet.reload.balance).to eq(balance)
end

Then('the transfer should still be {string}') do |status|
  transfer = @transfer || Transfer.last
  expect(transfer.reload.status).to eq(status)
end
