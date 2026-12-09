class EmailConfirmationMailer < ApplicationMailer
  def confirm(user, token)
    @user = user
    @token = token

    mail(to: user.email, subject: "Confirm your Uni Pay email address")
  end
end
