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
      sid = client_issues_codes? ? start_provider_verification : send_own_code
      AuditLog.record!("sms.sent", user: @transfer.sender, record: @transfer,
                       changes: { "provider_sid" => sid })

      Result.new(true, nil)
    rescue StandardError => e
      # Only the provider's error goes in the log, never the phone number.
      AuditLog.record!("sms.failed", user: @transfer.sender, record: @transfer, changes: { "error" => e.message })
      Result.new(false, e.message)
    end

    private

    def client
      self.class.client
    end

    def phone_number
      @transfer.sender.phone_number
    end

    # Twilio Verify texts a code it made itself; the row is only created once
    # Twilio has accepted the send, so a refusal leaves nothing behind.
    def client_issues_codes?
      client.respond_to?(:issues_own_codes?) && client.issues_own_codes?
    end

    def start_provider_verification
      sid = client.start_verification(to: phone_number).sid
      SmsVerification.issue_for_provider(@transfer, sid)
      sid
    end

    def send_own_code
      code = generate_code
      verification = SmsVerification.issue_for(@transfer, code)

      message = client.deliver(
        to: phone_number,
        body: "Your NYU Credits verification code is #{code}. It expires in 10 minutes."
      )
      verification.update!(provider_sid: message.sid)
      message.sid
    end

    def generate_code
      format("%06d", SecureRandom.random_number(1_000_000))
    end
  end
end
