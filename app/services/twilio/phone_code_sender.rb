module Twilio
  # Texts a code to a number a student wants to verify. Returns the
  # PhoneVerification, or nil if Twilio would not send it.
  class PhoneCodeSender
    def initialize(user, phone_number)
      @user = user
      @phone_number = phone_number
    end

    def call
      sent = CodeDelivery.new(VerificationSender.client).call(
        to: @phone_number,
        message: ->(code) { "Your Uni Pay code to verify this phone number is #{code}. It expires in 10 minutes." }
      )
      verification = PhoneVerification.issue(@user, @phone_number, code: sent.code, provider_sid: sent.sid)
      AuditLog.record!("sms.sent", user: @user, record: verification, changes: { "provider_sid" => sent.sid })
      verification
    rescue StandardError => e
      # Only the provider's error goes in the log, never the phone number.
      AuditLog.record!("sms.failed", user: @user, record: @user, changes: { "error" => e.message })
      nil
    end
  end
end
