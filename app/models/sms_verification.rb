class SmsVerification < ApplicationRecord
  MAX_ATTEMPTS = 3
  CODE_TTL = 10.minutes

  belongs_to :transfer

  validates :code_digest, :phone_last_four, :expires_at, presence: true

  def self.issue_for(transfer, code)
    create!(
      transfer: transfer,
      code_digest: digest(code),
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

    if ActiveSupport::SecurityUtils.secure_compare(code_digest, self.class.digest(code))
      update!(verified_at: Time.current)
      :ok
    else
      increment!(:attempts)
      locked? ? :locked : :invalid
    end
  end

  def masked_destination
    "***-***-#{phone_last_four}"
  end
end
