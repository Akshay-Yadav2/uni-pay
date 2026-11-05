class Transfer < ApplicationRecord
  STATUSES = %w[pending_verification completed cancelled].freeze

  belongs_to :sender, class_name: "User"
  belongs_to :recipient, class_name: "User"
  has_one :sms_verification, dependent: :destroy

  validates :amount, numericality: { only_integer: true, greater_than: 0 }
  validates :status, inclusion: { in: STATUSES }
  validate :recipient_differs_from_sender

  def complete!
    update!(status: "completed")
  end

  def cancel!
    update!(status: "cancelled")
  end

  def pending_verification?
    status == "pending_verification"
  end

  def requires_sms_verification?
    threshold = sender&.tenant&.sms_verification_threshold
    threshold.present? && amount.to_i >= threshold
  end

  private

  def recipient_differs_from_sender
    errors.add(:recipient, "cannot be the sender") if sender_id.present? && sender_id == recipient_id
  end
end
