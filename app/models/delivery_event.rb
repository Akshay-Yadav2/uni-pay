class DeliveryEvent < ApplicationRecord
  # SendGrid event names mapped onto the delivery states we show a student.
  # Engagement events (open, click, spamreport...) say nothing about whether the
  # mail arrived, so they map to nil and leave the receipt alone.
  DELIVERY_STATUSES = {
    "delivered" => "delivered",
    "deferred" => "deferred",
    "bounce" => "bounced",
    "dropped" => "dropped"
  }.freeze

  belongs_to :receipt, optional: true

  validates :provider_message_id, :event_type, :occurred_at, presence: true

  def delivery_status
    DELIVERY_STATUSES[event_type]
  end

  def hard_bounce?
    event_type == "bounce"
  end
end
