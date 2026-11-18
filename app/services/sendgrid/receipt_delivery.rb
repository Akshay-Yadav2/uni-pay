module Sendgrid
  # Hands a rendered receipt to the SendGrid v3 Mail Send endpoint and records
  # the outcome on the Receipt row.
  #
  # Unfinished:
  #   - we still render through ActionMailer; moving to a SendGrid dynamic
  #     template (template_id + dynamic_template_data) is the next step
  #   - retry/backoff lives in the job for now, not here
  class ReceiptDelivery
    # Injected by the test suite and by config/initializers in real environments.
    class << self
      attr_accessor :client
    end

    def initialize(receipt)
      @receipt = receipt
    end

    def call
      unless @receipt.deliverable?
        @receipt.mark_failed!(StandardError.new("address suppressed after an earlier bounce"))
        return @receipt
      end

      mail = ReceiptMailer.transaction_receipt(@receipt)

      response = self.class.client.send_mail(
        to: @receipt.recipient_email,
        subject: mail.subject,
        body: mail.body.to_s
      )

      @receipt.mark_sent!(response.message_id)
      log("email.sent", "provider_message_id" => response.message_id)
      @receipt
    rescue StandardError => e
      # A receipt that cannot be delivered must never undo the transaction it
      # describes, so the failure is recorded and swallowed here.
      @receipt.mark_failed!(e)
      log("email.failed", "error" => e.message)
      @receipt
    end

    private

    def log(event, changes)
      AuditLog.record!(event, user: @receipt.payment_transaction.user, record: @receipt, changes: changes)
    end
  end
end
