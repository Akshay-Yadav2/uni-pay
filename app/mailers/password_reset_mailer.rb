class PasswordResetMailer < ApplicationMailer
  def reset(user, token)
    @user = user
    @token = token
    mail(to: user.email, subject: "Reset your NYU Pay password")
  end
end
