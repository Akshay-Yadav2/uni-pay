# Emails a student the link that confirms their address, through the same
# email client as receipts. A failure is logged, never raised, so it can never
# undo the signup that queued it.
class DeliverEmailConfirmationJob < ApplicationJob
  queue_as :mailers

  def perform(user_id)
    user = User.find_by(id: user_id)
    return if user.nil? || user.email_confirmed?

    mail = EmailConfirmationMailer.confirm(user, EmailConfirmation.token_for(user))
    sent = Sendgrid::ReceiptDelivery.client.send_mail(to: user.email, subject: mail.subject, body: mail.body.to_s)
    AuditLog.record!("email.sent", user: user, record: user,
                                   changes: { "kind" => "email_confirmation", "provider_message_id" => sent.message_id })
  rescue StandardError => e
    AuditLog.record!("email.failed", user: user, record: user, changes: { "error" => e.message })
  end
end
