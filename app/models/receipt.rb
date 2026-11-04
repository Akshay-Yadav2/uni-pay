class Receipt < ApplicationRecord
  MAX_RESENDS_PER_DAY = 5

  belongs_to :transaction

  validates :recipient_email, presence: true
  validates :status, inclusion: { in: %w[pending sent failed] }

  scope :sent, -> { where(status: "sent") }
  scope :failed, -> { where(status: "failed") }

  def self.resends_today_for(transaction)
    where(transaction: transaction)
      .where(created_at: Time.zone.now.all_day)
      .sum(:resend_count)
  end

  def mark_sent!(provider_message_id)
    update!(status: "sent", provider_message_id: provider_message_id, sent_at: Time.current)
  end

  def mark_failed!(error)
    update!(status: "failed", error_message: error.message)
  end
end
