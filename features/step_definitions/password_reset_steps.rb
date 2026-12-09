When("I follow the forgot password link") do
  click_link "Forgot password?"
end

When("I request a password reset for {string}") do |email|
  fill_in "NYU email", with: email
  click_button "Send reset link"
end

Then("a password reset email should be sent to {string}") do |email|
  @reset_mail = FakeSendgrid.mails.find do |mail|
    mail.to == email && mail.subject == "Reset your Uni Pay password"
  end
  expect(@reset_mail).not_to be_nil
end

When("I follow the password reset link in that email") do
  href = Nokogiri::HTML(@reset_mail.body).at_css("a")["href"]
  visit URI(href).request_uri
end

When("I set a new password to {string}") do |password|
  fill_in "New password", with: password
  fill_in "Confirm new password", with: password
  click_button "Update password"
end
