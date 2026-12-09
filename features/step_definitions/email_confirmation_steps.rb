# Steps for the email confirmation scenarios in feature 17

Then('a confirmation email should have been sent to my email address') do
  mails = FakeSendgrid.mails.select { |m| m.to == @user.email && m.subject == 'Confirm your Uni Pay email address' }
  expect(mails.size).to eq(1)
end

When('I follow the confirmation link in that email') do
  mail = FakeSendgrid.mails.reverse.find { |m| m.subject == 'Confirm your Uni Pay email address' }
  href = Nokogiri::HTML(mail.body).at_css('a')['href']
  visit URI(href).request_uri
end

When('I visit a confirmation link with the token {string}') do |token|
  visit email_confirmation_path(token: token)
end

Then('my email address should be confirmed') do
  expect(@user.reload).to be_email_confirmed
end

Then('my email address should not be confirmed') do
  expect(@user.reload).not_to be_email_confirmed
end
