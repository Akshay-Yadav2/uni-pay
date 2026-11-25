# A code texted to a number a student wants to put on their account. The
# number is only saved on the user once the code is confirmed.
class PhoneVerification < ApplicationRecord
  include OneTimeCode

  RESEND_WAIT = 1.minute

  belongs_to :user

  validates :phone_number, presence: true

  # code is nil when Twilio Verify made the code and will check it.
  def self.issue(user, phone_number, code:, provider_sid:)
    create!(
      user: user,
      phone_number: phone_number,
      code_digest: code && digest(code),
      checked_by_provider: code.nil?,
      provider_sid: provider_sid,
      expires_at: CODE_TTL.from_now
    )
  end

  def self.too_soon_for?(user)
    where(user: user).where(created_at: RESEND_WAIT.ago..).exists?
  end

  def self.pending_for(user)
    where(user: user, verified_at: nil).order(created_at: :desc).first
  end

  def confirm!(code)
    result = verify(code)
    user.update!(phone_number: phone_number, phone_verified_at: Time.current) if result == :ok
    result
  end

  def code_destination
    phone_number
  end

  def masked_destination
    "***-***-#{phone_number.last(4)}"
  end
end
