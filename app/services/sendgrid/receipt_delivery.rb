module Sendgrid
  # Hands a rendered receipt to the SendGrid v3 Mail Send endpoint and records
  # the outcome on the Receipt row.
  #
  # Unfinished:
  #   - we still render through ActionMailer; moving to a SendGrid dynamic
  #     template (template_id + dynamic_template_data) is the next step
  #   - retry/backoff lives in the job for now, not here
  class ReceiptDelivery
    CLIENT = nil # set to SendGrid::API.new(api_key: ...) in config/initializers/sendgrid.rb

    def initialize(receipt)
      @receipt = receipt
    end

    def call
      mail = ReceiptMailer.transaction_receipt(@receipt)

      response = CLIENT.send_mail(
        to: @receipt.recipient_email,
        subject: mail.subject,
        body: mail.body.to_s
      )

      @receipt.mark_sent!(response.message_id)
      @receipt
    rescue StandardError => e
      @receipt.mark_failed!(e)
      raise
    end
  end
end
