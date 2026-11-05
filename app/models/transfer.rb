class Transfer < ApplicationRecord
  STATUSES = %w[pending_verification completed cancelled reversed].freeze

  belongs_to :sender, class_name: "User"
  belongs_to :recipient, class_name: "User"
  has_one :sms_verification, dependent: :destroy
  has_many :disputes, dependent: :destroy

  before_validation :assign_reference, on: :create

  validates :amount, numericality: { only_integer: true, greater_than: 0 }
  validates :status, inclusion: { in: STATUSES }
  validates :reference, uniqueness: true, allow_nil: true
  validate :recipient_differs_from_sender

  def complete!
    return false unless sender_can_cover?

    transaction do
      sender_wallet = wallet_for(sender)
      recipient_wallet = wallet_for(recipient)

      sender_wallet.lock!
      sender_wallet.ledger_entries.create!(
        amount: -amount,
        description: "Transfer to #{recipient.display_name}",
        entry_type: "transfer_out"
      )
      sender_wallet.update!(balance: sender_wallet.balance - amount)

      recipient_wallet.ledger_entries.create!(
        amount: amount,
        description: "Transfer from #{sender.display_name}",
        entry_type: "transfer_in"
      )
      recipient_wallet.update!(balance: recipient_wallet.balance + amount)

      update!(status: "completed")
    end

    true
  end

  def sender_can_cover?
    sender.wallet.present? && sender.wallet.balance >= amount.to_i
  end

  def cancel!
    update!(status: "cancelled")
  end

  def reversed?
    status == "reversed"
  end

  def pending_verification?
    status == "pending_verification"
  end

  def requires_sms_verification?
    threshold = sender&.tenant&.sms_verification_threshold
    threshold.present? && amount.to_i >= threshold
  end

  private

  def assign_reference
    self.reference ||= "T-#{SecureRandom.hex(4).upcase}"
  end

  def wallet_for(user)
    user.wallet || user.create_wallet!(balance: 0)
  end

  def recipient_differs_from_sender
    errors.add(:recipient, "cannot be the sender") if sender_id.present? && sender_id == recipient_id
  end
end
