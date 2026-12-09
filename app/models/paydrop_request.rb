# A PayDrop the sender has started but the recipient has not confirmed yet.
# Credits only move once the sender types in the code shown on the recipient's phone.
# Above SMS_THRESHOLD the sender must also confirm a Twilio SMS code (spec section 2.3).
class PaydropRequest < ApplicationRecord
  STATUSES = %w[pending verifying completed expired cancelled].freeze
  SMS_THRESHOLD = 100
  EXPIRES_IN = 2.minutes
  MAX_ATTEMPTS = 3
  VIP_ONLY_MESSAGE = "PayDrop is available to NYU Violet VIP members only".freeze

  belongs_to :sender, class_name: "User"
  belongs_to :recipient, class_name: "User"
  belongs_to :transfer, optional: true

  validates :amount, numericality: { only_integer: true, greater_than: 0 }
  validates :status, inclusion: { in: STATUSES }
  validate :sender_is_vip, :recipient_differs_from_sender, :phone_verified_for_large_amounts, on: :create
  validate :sender_can_cover_amount, :within_daily_limit, on: :create, if: :amount_valid?

  before_validation :assign_code_and_expiry, on: :create

  scope :pending, -> { where(status: "pending") }

  def self.incoming_for(user)
    pending.where(recipient: user).order(created_at: :desc).first
  end

  # The PayDrop most recently paid to the user, if it went through in the last 2 minutes,
  # so their PayDrop page can pop up "Payment received".
  def self.recently_received_by(user)
    where(recipient: user, status: "completed", updated_at: EXPIRES_IN.ago..).order(updated_at: :desc).first
  end

  # Returns :completed, :sms_required, :sms_failed, :incorrect, :cancelled, :expired
  # or :insufficient_balance.
  def confirm!(entered_code)
    return status.to_sym unless status == "pending"
    return expire! if expired?
    return wrong_code! unless ActiveSupport::SecurityUtils.secure_compare(code, entered_code.to_s.strip)

    requires_sms_verification? ? start_sms_verification! : complete_transfer!
  end

  def requires_sms_verification?
    amount.to_i > SMS_THRESHOLD
  end

  def expired?
    expires_at.past?
  end

  def fee
    0 # VIP members never pay a platform fee on PayDrop.
  end

  private

  def assign_code_and_expiry
    self.code ||= SecureRandom.random_number(100_000..999_999).to_s
    self.expires_at ||= EXPIRES_IN.from_now
  end

  def expire!
    update!(status: "expired")
    :expired
  end

  def wrong_code!
    increment(:attempts)
    self.status = "cancelled" if attempts >= MAX_ATTEMPTS
    save!
    status == "cancelled" ? :cancelled : :incorrect
  end

  def complete_transfer!
    transaction do
      new_transfer = Transfer.create!(sender: sender, recipient: recipient, amount: amount,
                                      channel: "paydrop", fee: fee)
      raise ActiveRecord::Rollback unless new_transfer.complete!

      update!(status: "completed", transfer: new_transfer)
    end
    completed? ? :completed : :insufficient_balance
  end

  # The recipient's code was right; now the sender confirms an SMS code. The transfer is
  # completed (or cancelled) by the shared SMS verification flow, which updates this request.
  def start_sms_verification!
    pending_transfer = Transfer.create!(sender: sender, recipient: recipient, amount: amount,
                                        channel: "paydrop", fee: fee)

    if Twilio::VerificationSender.new(pending_transfer).call.ok?
      update!(status: "verifying", transfer: pending_transfer)
      :sms_required
    else
      pending_transfer.destroy!
      :sms_failed
    end
  end

  def completed?
    status == "completed"
  end

  def amount_valid?
    errors[:amount].empty? && amount.to_i.positive?
  end

  def sender_is_vip
    errors.add(:base, VIP_ONLY_MESSAGE) unless sender&.vip?
  end

  def phone_verified_for_large_amounts
    return unless requires_sms_verification? && sender && !sender.phone_verified?

    errors.add(:base, "Verify a phone number before sending PayDrops over #{SMS_THRESHOLD} credits")
  end

  def recipient_differs_from_sender
    errors.add(:recipient, "cannot be the sender") if sender_id.present? && sender_id == recipient_id
  end

  def sender_can_cover_amount
    errors.add(:base, "Insufficient balance") if sender && sender.wallet&.balance.to_i < amount
  end

  def within_daily_limit
    return unless sender

    errors.add(:base, Transfer.daily_limit_message(sender)) if Transfer.over_daily_limit?(sender, amount)
  end
end
