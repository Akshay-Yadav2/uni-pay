# Emails a student the confirmation of a reward they redeemed, with a QR code
# that opens their reward pass. Sent through the same email client as receipts.
# A failure is logged, never raised, so it can never undo the redemption.
class DeliverRedemptionConfirmationJob < ApplicationJob
  queue_as :mailers

  def perform(redemption_id)
    redemption = MarketplaceRedemption.includes(:user, :marketplace_item).find_by(id: redemption_id)
    return unless redemption

    user = redemption.user
    mail = RewardRedemptionMailer.confirmation(redemption)
    sent = Sendgrid::ReceiptDelivery.client.send_mail(to: user.email, subject: mail.subject, body: mail.body.to_s)
    AuditLog.record!("email.sent", user: user, record: redemption,
                                   changes: { "kind" => "redemption_confirmation",
                                              "provider_message_id" => sent.message_id })
  rescue StandardError => e
    AuditLog.record!("email.failed", user: user, record: redemption, changes: { "error" => e.message }) if redemption
  end
end
