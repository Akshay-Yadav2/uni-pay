module Sendgrid
  # Takes a verified batch of SendGrid events and applies them to the receipts
  # they belong to. An event for a message id we do not know is still recorded
  # and acknowledged, so SendGrid stops retrying it.
  class EventIngest
    def initialize(events)
      @events = Array(events)
    end

    def call
      @events.each { |payload| ingest(payload) }
    end

    private

    def ingest(payload)
      message_id = payload["sg_message_id"]
      receipt = Receipt.find_by(provider_message_id: sent_message_id(message_id))

      event = DeliveryEvent.create!(
        receipt: receipt,
        provider_message_id: message_id,
        event_type: payload["event"],
        reason: payload["reason"],
        occurred_at: Time.at(payload["timestamp"].to_i),
        payload: payload
      )

      return if receipt.nil? || event.delivery_status.nil?

      receipt.update!(
        delivery_status: event.delivery_status,
        delivery_status_at: event.occurred_at
      )

      suppress(receipt.recipient_email, payload["reason"]) if event.hard_bounce?
    end

    # SendGrid's events quote the X-Message-Id it returned when the mail was
    # sent, followed by ".filter..." routing details we never stored.
    def sent_message_id(sg_message_id)
      sg_message_id.to_s.split(".filter").first
    end

    # A hard bounce means the address is bad, so nothing else should be sent to
    # it. Repeat bounces must not pile up duplicate rows.
    def suppress(address, reason)
      SuppressedEmail.find_or_create_by!(address: address.to_s.strip.downcase) do |record|
        record.reason = reason
        record.suppressed_at = Time.current
      end
    end
  end
end
