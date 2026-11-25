module Sendgrid
  # For demoing feature 18 without a SendGrid account: builds the event SendGrid
  # would post after delivering a receipt, signs it the way SendGrid signs, and
  # sends it through the app's real webhook endpoint (routing, signature check
  # and event ingest all run). Only the key pair is a throwaway one, since
  # SendGrid's private key is SendGrid's.
  #
  #   bin/rails "sendgrid:demo_event[delivered]"
  class DemoEvent
    EVENTS = %w[delivered deferred bounce dropped].freeze
    BOUNCE_REASON = "550 5.1.1 The email account that you tried to reach does not exist".freeze

    Result = Struct.new(:ok?, :http_status, :message)

    def initialize(event:, receipt_id: nil)
      @event = event.to_s
      @receipt_id = receipt_id
    end

    def call
      return refuse("Use one of: #{EVENTS.to_sentence(last_word_connector: ' or ')}.") unless EVENTS.include?(@event)

      receipt = find_receipt
      return refuse("No sent receipt found. Pay for something with a confirmed email first.") unless receipt

      status = post_signed(payload_for(receipt))
      Result.new(status == 200, status, summary(receipt.reload, status))
    end

    private

    def find_receipt
      sent = Receipt.where(status: "sent").where.not(provider_message_id: nil)
      @receipt_id ? sent.find_by(id: @receipt_id) : sent.order(created_at: :desc).first
    end

    # The fields SendGrid's Event Webhook sends for delivery events.
    def payload_for(receipt)
      event = {
        "email" => receipt.recipient_email,
        "timestamp" => Time.current.to_i,
        "smtp-id" => "<#{receipt.provider_message_id}>",
        "event" => @event,
        "sg_event_id" => SecureRandom.urlsafe_base64(16),
        "sg_message_id" => "#{receipt.provider_message_id}.filterdrecv-demo-1-#{SecureRandom.hex(4).upcase}-1.0"
      }
      event.merge!("reason" => BOUNCE_REASON, "status" => "5.1.1", "type" => "bounce") if @event == "bounce"
      [ event ]
    end

    def post_signed(events)
      signer = EventSigner.generate
      body = events.to_json
      timestamp = Time.current.to_i.to_s

      with_public_key(signer.public_key) do
        response = Rack::MockRequest.new(Rails.application).post(
          "/webhooks/sendgrid/events",
          input: body,
          "HTTP_HOST" => "localhost",
          "CONTENT_TYPE" => "application/json",
          "HTTP_X_TWILIO_EMAIL_EVENT_WEBHOOK_SIGNATURE" => signer.sign(body, timestamp),
          "HTTP_X_TWILIO_EMAIL_EVENT_WEBHOOK_TIMESTAMP" => timestamp
        )
        response.status
      end
    end

    def with_public_key(key)
      previous = SignatureVerifier.instance_variable_get(:@public_key)
      SignatureVerifier.public_key = key
      yield
    ensure
      SignatureVerifier.public_key = previous
    end

    def summary(receipt, status)
      return "The webhook answered HTTP #{status}; the receipt was not updated." unless status == 200

      zone = receipt.payment_transaction.tenant&.time_zone || "UTC"
      "Signed SendGrid \"#{@event}\" event for receipt ##{receipt.id} accepted (HTTP 200). " \
        "Refresh the receipts page: it now says \"#{receipt.delivery_label(zone)}\"."
    end

    def refuse(message)
      Result.new(false, nil, message)
    end
  end
end
