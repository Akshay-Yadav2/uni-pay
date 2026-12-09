# Thanks a student for creating an account, whether they signed up with a
# password or with Google. Sent through the same email client as receipts.
# A failure is logged, never raised, so it can never undo the signup.
class DeliverWelcomeEmailJob < ApplicationJob
  queue_as :mailers

  def perform(user_id)
    user = User.find_by(id: user_id)
    return unless user

    mail = WelcomeMailer.welcome(user)
    sent = Sendgrid::ReceiptDelivery.client.send_mail(to: user.email, subject: mail.subject, body: mail.body.to_s)
    AuditLog.record!("email.sent", user: user, record: user,
                                   changes: { "kind" => "welcome", "provider_message_id" => sent.message_id })
  rescue StandardError => e
    AuditLog.record!("email.failed", user: user, record: user, changes: { "error" => e.message }) if user
  end
end
