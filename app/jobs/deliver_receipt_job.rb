class DeliverReceiptJob < ApplicationJob
  queue_as :mailers

  retry_on StandardError, wait: :polynomially_longer, attempts: 3

  def perform(receipt_id)
    receipt = Receipt.find(receipt_id)
    return if receipt.status == 'sent'

    Sendgrid::ReceiptDelivery.new(receipt).call
  end
end
