class EmailConfirmationMailer < ApplicationMailer
  def confirm(user, token)
    @user = user
    @token = token

    mail(to: user.email, subject: "Confirm your NYU Pay email address")
  end
end
