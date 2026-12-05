class DeliverPasswordResetJob < ApplicationJob
  queue_as :mailers

  def perform(user_id)
    user = User.find_by(id: user_id)
    return unless user

    mail = PasswordResetMailer.reset(user, PasswordReset.token_for(user))
    Sendgrid::ReceiptDelivery.client.send_mail(to: user.email, subject: mail.subject, body: mail.body.to_s)
  rescue StandardError => e
    Rails.logger.error("Password reset email failed for user #{user_id}: #{e.class}")
  end
end
