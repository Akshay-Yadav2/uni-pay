class Transfer < ApplicationRecord
  STATUSES = %w[pending_verification completed cancelled reversed].freeze

  belongs_to :sender, class_name: "User"
  belongs_to :recipient, class_name: "User"
  # A resend adds a new code; the newest one is the one that counts.
  has_many :sms_verifications, dependent: :destroy
  has_one :sms_verification, -> { order(created_at: :desc, id: :desc) }, inverse_of: :transfer
  has_many :disputes, dependent: :destroy
  has_one :paydrop_request, dependent: :nullify

  PLATFORM_FEE_PERCENT = 2

  before_validation :assign_reference, :assign_fee, on: :create

  validates :amount, numericality: { only_integer: true, greater_than: 0 }
  validates :status, inclusion: { in: STATUSES }
  validates :reference, uniqueness: true, allow_nil: true
  validate :recipient_differs_from_sender
  validate :unlimited_credits_go_to_students

  # Statuses that use up the sender's daily allowance. Pending SMS transfers count
  # too, so several of them can't be started and then confirmed past the limit.
  COUNTED_TOWARD_LIMIT = %w[completed pending_verification].freeze

  # Credits the user has sent (or started sending) since midnight. A transfer counts
  # on the day it was started, even if the SMS code is confirmed after midnight.
  def self.sent_today_by(user)
    where(sender: user, status: COUNTED_TOWARD_LIMIT, created_at: Time.current.all_day).sum(:amount)
  end

  # True when sending this many more credits today would take the sender over their tier's limit.
  def self.over_daily_limit?(sender, amount)
    return false if sender.unlimited_credits?

    sent_today_by(sender) + amount.to_i > daily_limit_for(sender)
  end

  def self.daily_limit_message(sender)
    "Daily transfer limit of #{daily_limit_for(sender)} credits reached"
  end

  def daily_limit
    self.class.daily_limit_for(sender)
  end

  def exceeds_daily_limit?
    self.class.over_daily_limit?(sender, amount)
  end

  def complete!
    return false unless sender_can_cover?

    transaction do
      sender_wallet = wallet_for(sender)
      recipient_wallet = wallet_for(recipient)

      # An admin's credits are unlimited: nothing comes out of their wallet, so nothing goes in its
      # ledger either (the transfer itself and the audit log record the send).
      debit_sender(sender_wallet) unless sender.unlimited_credits?

      recipient_wallet.ledger_entries.create!(
        amount: amount,
        description: sender.unlimited_credits? ? "From campus admin" : "Transfer from #{sender.display_name}",
        entry_type: "transfer_in"
      )
      recipient_wallet.update!(balance: recipient_wallet.balance + amount)

      update!(status: "completed")
      AuditLog.record!("transfer.sent", user: sender, record: self,
                       changes: { "amount" => amount, "fee" => fee, "recipient_id" => recipient_id,
                                  "channel" => channel, "unlimited" => sender.unlimited_credits? })
      paydrop_request&.update!(status: "completed")
    end

    true
  end

  def sender_can_cover?
    return true if sender.unlimited_credits?

    sender.wallet.present? && sender.wallet.balance >= amount.to_i + fee.to_i
  end

  def cancel!
    update!(status: "cancelled")
    paydrop_request&.update!(status: "cancelled")
  end

  def reversed?
    status == "reversed"
  end

  def pending_verification?
    status == "pending_verification"
  end

  def requires_sms_verification?
    return false if sender&.unlimited_credits?

    threshold = sender&.tenant&.sms_verification_threshold
    threshold.present? && amount.to_i >= threshold
  end

  private

  def assign_reference
    self.reference ||= "T-#{SecureRandom.hex(4).upcase}"
  end

  # Free students pay 2% (rounded up) on standard sends; VIPs and PayDrop never do.
  def assign_fee
    self.fee = channel == "standard" && sender && !sender.vip? && !sender.unlimited_credits? ? (amount.to_i * PLATFORM_FEE_PERCENT / 100.0).ceil : 0
  end

  def debit_sender(sender_wallet)
    sender_wallet.lock!
    sender_wallet.ledger_entries.create!(
      amount: -amount,
      description: "Transfer to #{recipient.display_name}",
      entry_type: "transfer_out"
    )
    if fee.positive?
      sender_wallet.ledger_entries.create!(amount: -fee, description: "Platform fee", entry_type: "platform_fee")
    end
    sender_wallet.update!(balance: sender_wallet.balance - amount - fee)
  end

  def wallet_for(user)
    user.wallet || user.create_wallet!(balance: 0)
  end

  # Unlimited credits are for students only, so admins can't mint credits for staff or themselves.
  def unlimited_credits_go_to_students
    return unless sender&.unlimited_credits? && recipient && recipient.role != "student"

    errors.add(:base, "Admins can only send credits to students.")
  end

  def recipient_differs_from_sender
    errors.add(:recipient, "cannot be the sender") if sender_id.present? && sender_id == recipient_id
  end

  def self.daily_limit_for(sender)
    sender.wallet&.daily_transfer_limit || SystemParameter.daily_limit_for(sender.tier)
  end
end
