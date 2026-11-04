module Sendgrid
  # Takes a verified batch of SendGrid events and applies them to the receipts
  # they belong to. Unknown message ids are skipped so SendGrid stops retrying.
  #
  # Still to do:
  #   - suppress the address on a hard bounce (story 3)
  #   - de-duplicate events SendGrid sends more than once
  class EventIngest
    def initialize(events)
      @events = Array(events)
    end

    def call
      @events.each { |payload| ingest(payload) }
    end

    private

    def ingest(payload)
      message_id = payload['sg_message_id']
      receipt = Receipt.find_by(provider_message_id: message_id)

      event = DeliveryEvent.create!(
        receipt: receipt,
        provider_message_id: message_id,
        event_type: payload['event'],
        reason: payload['reason'],
        occurred_at: Time.at(payload['timestamp'].to_i),
        payload: payload
      )

      return if receipt.nil? || event.delivery_status.nil?

      receipt.update!(
        delivery_status: event.delivery_status,
        delivery_status_at: event.occurred_at
      )
    end
  end
end
