class Receipt < ApplicationRecord
  MAX_RESENDS_PER_DAY = 5

  # What SendGrid's delivery webhook last said, in the words a student sees.
  DELIVERY_LABELS = {
    "delivered" => "Delivered",
    "deferred" => "Delivery delayed",
    "bounced" => "Bounced",
    "dropped" => "Not delivered"
  }.freeze

  # "transaction" is already an ActiveRecord method, so the association needs another name.
  belongs_to :payment_transaction, class_name: "Transaction", foreign_key: :transaction_id

  validates :recipient_email, presence: true
  validates :status, inclusion: { in: %w[pending sent failed] }

  scope :sent, -> { where(status: "sent") }
  scope :failed, -> { where(status: "failed") }

  def self.resends_today_for(transaction)
    where(payment_transaction: transaction)
      .where(created_at: Time.zone.now.all_day)
      .sum(:resend_count)
  end

  def self.resend_allowed_for?(transaction)
    resends_today_for(transaction) < MAX_RESENDS_PER_DAY
  end

  # Nothing should be sent to an address an earlier bounce has suppressed.
  def deliverable?
    !SuppressedEmail.suppressed?(recipient_email)
  end

  def delivery_label(time_zone)
    label = DELIVERY_LABELS[delivery_status]
    return "Sent, waiting for a delivery report" unless label && delivery_status_at

    "#{label} #{delivery_status_at.in_time_zone(time_zone).strftime('%b %-d, %-l:%M %p')}"
  end

  def mark_sent!(provider_message_id)
    update!(status: "sent", provider_message_id: provider_message_id, sent_at: Time.current)
  end

  def mark_failed!(error)
    update!(status: "failed", error_message: error.message)
  end
end
