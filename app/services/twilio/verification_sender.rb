module Twilio
  # Generates a one-time code, stores its digest, and texts it to the sender.
  #
  # Still a work in progress:
  #   - resend rate limiting (60s) is not written yet
  class VerificationSender
    Result = Struct.new(:ok?, :error)

    # Injected by the test suite and by config/initializers in real environments.
    class << self
      attr_accessor :client
    end

    def initialize(transfer)
      @transfer = transfer
    end

    def call
      code = generate_code
      verification = SmsVerification.issue_for(@transfer, code)

      message = self.class.client.deliver(
        to: @transfer.sender.phone_number,
        body: "Your NYU Credits verification code is #{code}. It expires in 10 minutes."
      )
      verification.update!(provider_sid: message.sid)
      AuditLog.record!("sms.sent", user: @transfer.sender, record: @transfer,
                       changes: { "provider_sid" => message.sid })

      Result.new(true, nil)
    rescue StandardError => e
      # Only the provider's error goes in the log, never the phone number.
      AuditLog.record!("sms.failed", user: @transfer.sender, record: @transfer, changes: { "error" => e.message })
      Result.new(false, e.message)
    end

    private

    def generate_code
      format("%06d", SecureRandom.random_number(1_000_000))
    end
  end
end
