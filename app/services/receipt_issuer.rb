# Creates the Receipt row for a completed transaction and queues its delivery.
# Students who have not confirmed their address get no receipt at all.
class ReceiptIssuer
  def initialize(transaction, resend: false)
    @transaction = transaction
    @user = transaction.user
    @resend = resend
  end

  def call
    return nil unless @user.email_confirmed?

    receipt = Receipt.create!(
      payment_transaction: @transaction,
      recipient_email: @user.email,
      resend_count: @resend ? 1 : 0
    )
    DeliverReceiptJob.perform_later(receipt.id)
    receipt
  end
end
