class ReceiptMailer < ApplicationMailer
  def transaction_receipt(receipt)
    @receipt = receipt
    @transaction = receipt.payment_transaction
    @user = @transaction.user

    mail(
      to: receipt.recipient_email,
      subject: "Receipt for your #{@transaction.kind} of #{@transaction.amount} credits"
    )
  end
end
