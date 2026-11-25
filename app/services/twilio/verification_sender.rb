module Twilio
  # Texts the sender a one-time code for a transfer over the SMS threshold.
  # With Twilio Verify (the client issues its own codes) Twilio makes and checks
  # the code; otherwise the app generates it and keeps only a digest.
  class VerificationSender
    Result = Struct.new(:ok?, :error)

    # Set by config/initializers/messaging_clients.rb; tests inject fakes.
    class << self
      attr_accessor :client
    end

    def initialize(transfer)
      @transfer = transfer
    end

    def call
      sent = CodeDelivery.new(self.class.client).call(
        to: @transfer.sender.phone_number,
        message: ->(code) { "Your NYU Credits verification code is #{code}. It expires in 10 minutes." }
      )
      record_verification(sent)
      AuditLog.record!("sms.sent", user: @transfer.sender, record: @transfer,
                       changes: { "provider_sid" => sent.sid })

      Result.new(true, nil)
    rescue StandardError => e
      # Only the provider's error goes in the log, never the phone number.
      AuditLog.record!("sms.failed", user: @transfer.sender, record: @transfer, changes: { "error" => e.message })
      Result.new(false, e.message)
    end

    private

    # Created only after the provider accepted the send, so a refusal leaves
    # no verification behind.
    def record_verification(sent)
      if sent.code
        SmsVerification.issue_for(@transfer, sent.code, provider_sid: sent.sid)
      else
        SmsVerification.issue_for_provider(@transfer, sent.sid)
      end
    end
  end
end
