# A six digit code texted to a phone, shared by transfer verifications and
# phone number verifications. Either the app keeps a digest of a code it made,
# or Twilio Verify made the code and checks it (checked_by_provider). In both
# cases the app enforces its own expiry and attempt limit.
#
# Including models provide #code_destination, the full number the code went to.
module OneTimeCode
  extend ActiveSupport::Concern

  MAX_ATTEMPTS = 3
  CODE_TTL = 10.minutes
  RESEND_WAIT = 1.minute

  included do
    validates :expires_at, presence: true
    validates :code_digest, presence: true, unless: :checked_by_provider?
  end

  class_methods do
    def digest(code)
      Digest::SHA256.hexdigest("#{code}#{Rails.application.secret_key_base}")
    end
  end

  def expired?
    expires_at.past?
  end

  def locked?
    attempts >= MAX_ATTEMPTS
  end

  def verify(code)
    return :locked if locked?
    return :expired if expired?

    if code_matches?(code)
      update!(verified_at: Time.current)
      :ok
    else
      increment!(:attempts)
      locked? ? :locked : :invalid
    end
  rescue Twilio::VerifyClient::DeliveryError
    # Twilio being down is not the student's mistake, so no attempt is spent.
    :unavailable
  end

  def code_matches?(code)
    if checked_by_provider?
      Twilio::VerificationSender.client.check_code(to: code_destination, code: code)
    else
      ActiveSupport::SecurityUtils.secure_compare(code_digest, self.class.digest(code))
    end
  end
end
