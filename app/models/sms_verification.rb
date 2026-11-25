class SmsVerification < ApplicationRecord
  include OneTimeCode

  belongs_to :transfer

  validates :phone_last_four, presence: true

  def self.issue_for(transfer, code, provider_sid: nil)
    create!(
      transfer: transfer,
      code_digest: digest(code),
      provider_sid: provider_sid,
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

  def code_destination
    transfer.sender.phone_number
  end

  def masked_destination
    "***-***-#{phone_last_four}"
  end
end
