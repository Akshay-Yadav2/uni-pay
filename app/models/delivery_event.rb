class DeliveryEvent < ApplicationRecord
  # SendGrid event name -> the delivery_status we store on the receipt.
  STATUS_FOR_EVENT = {
    'delivered' => 'delivered',
    'bounce' => 'bounced',
    'blocked' => 'bounced',
    'dropped' => 'dropped',
    'deferred' => 'deferred',
    'spamreport' => 'spam'
  }.freeze

  HARD_BOUNCE_EVENTS = %w[bounce blocked].freeze

  belongs_to :receipt, optional: true

  validates :provider_message_id, :event_type, :occurred_at, presence: true

  def delivery_status
    STATUS_FOR_EVENT[event_type]
  end

  def hard_bounce?
    HARD_BOUNCE_EVENTS.include?(event_type)
  end
end
