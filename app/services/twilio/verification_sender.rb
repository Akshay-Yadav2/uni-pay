module Twilio
  # Generates a one-time code, stores its digest, and texts it to the sender.
  #
  # Still a work in progress:
  #   - resend rate limiting (60s) is not written yet
  #   - audit log entry on failure is not written yet
  class VerificationSender
    Result = Struct.new(:ok?, :error)

    CLIENT = nil # replaced by the real Twilio::REST::Client in config/initializers

    def initialize(transfer)
      @transfer = transfer
    end

    def call
      code = generate_code
      verification = SmsVerification.issue_for(@transfer, code)

      message = CLIENT.deliver(
        to: @transfer.sender.phone_number,
        body: "Your NYU Credits verification code is #{code}. It expires in 10 minutes."
      )
      verification.update!(provider_sid: message.sid)

      Result.new(true, nil)
    rescue StandardError => e
      # TODO: write the provider error code to the audit log (never the full number)
      Result.new(false, e.message)
    end

    private

    def generate_code
      format('%06d', SecureRandom.random_number(1_000_000))
    end
  end
end
