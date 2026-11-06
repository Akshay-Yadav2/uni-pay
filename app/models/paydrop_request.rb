# A PayDrop the sender has started but the recipient has not confirmed yet.
# Credits only move once the sender types in the code shown on the recipient's phone.
class PaydropRequest < ApplicationRecord
  STATUSES = %w[pending completed expired cancelled].freeze
  EXPIRES_IN = 2.minutes
  MAX_ATTEMPTS = 3
  VIP_ONLY_MESSAGE = "PayDrop is available to NYU Violet VIP members only".freeze

  belongs_to :sender, class_name: "User"
  belongs_to :recipient, class_name: "User"
  belongs_to :transfer, optional: true

  validates :amount, numericality: { only_integer: true, greater_than: 0 }
  validates :status, inclusion: { in: STATUSES }
  validate :sender_is_vip, :recipient_differs_from_sender, on: :create
  validate :sender_can_cover_amount, :within_daily_limit, on: :create, if: :amount_valid?

  before_validation :assign_code_and_expiry, on: :create

  scope :pending, -> { where(status: "pending") }

  def self.incoming_for(user)
    pending.where(recipient: user).order(created_at: :desc).first
  end

  # Returns :completed, :incorrect, :cancelled, :expired or :insufficient_balance.
  def confirm!(entered_code)
    return status.to_sym unless status == "pending"
    return expire! if expired?
    return wrong_code! unless ActiveSupport::SecurityUtils.secure_compare(code, entered_code.to_s.strip)

    complete_transfer!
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

  def completed?
    status == "completed"
  end

  def amount_valid?
    errors[:amount].empty? && amount.to_i.positive?
  end

  def sender_is_vip
    errors.add(:base, VIP_ONLY_MESSAGE) unless sender&.vip?
  end

  def recipient_differs_from_sender
    errors.add(:recipient, "cannot be the sender") if sender_id.present? && sender_id == recipient_id
  end

  def sender_can_cover_amount
    errors.add(:base, "Insufficient balance") if sender && sender.wallet&.balance.to_i < amount
  end

  def within_daily_limit
    return unless sender

    limit = sender.wallet&.daily_transfer_limit || SystemParameter.daily_limit_for(sender.tier)
    sent_today = sender.sent_transfers.where(status: "completed", created_at: Time.current.all_day).sum(:amount)
    errors.add(:base, "Daily transfer limit of #{limit} credits reached") if sent_today + amount > limit
  end
end
