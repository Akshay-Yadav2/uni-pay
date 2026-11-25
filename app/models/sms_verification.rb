class SmsVerification < ApplicationRecord
  MAX_ATTEMPTS = 3
  CODE_TTL = 10.minutes

  belongs_to :transfer

  validates :phone_last_four, :expires_at, presence: true
  validates :code_digest, presence: true, unless: :checked_by_provider?

  def self.issue_for(transfer, code)
    create!(
      transfer: transfer,
      code_digest: digest(code),
      phone_last_four: transfer.sender.phone_number.last(4),
      expires_at: CODE_TTL.from_now
    )
  end

  # Twilio Verify generated the code and will check it; only its sid is kept.
  def self.issue_for_provider(transfer, provider_sid)
    create!(
      transfer: transfer,
      checked_by_provider: true,
      provider_sid: provider_sid,
      phone_last_four: transfer.sender.phone_number.last(4),
      expires_at: CODE_TTL.from_now
    )
  end

  def self.digest(code)
    Digest::SHA256.hexdigest("#{code}#{Rails.application.secret_key_base}")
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
      Twilio::VerificationSender.client.check_code(to: transfer.sender.phone_number, code: code)
    else
      ActiveSupport::SecurityUtils.secure_compare(code_digest, self.class.digest(code))
    end
  end

  def masked_destination
    "***-***-#{phone_last_four}"
  end
end
