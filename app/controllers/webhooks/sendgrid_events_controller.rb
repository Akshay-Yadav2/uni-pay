module Webhooks
  class SendgridEventsController < ActionController::API
    def create
      unless signature_valid?
        AuditLog.create!(event: "sendgrid_webhook_rejected", ip_address: request.remote_ip)
        return head :forbidden
      end

      Sendgrid::EventIngest.new(events).call
      head :ok
    end

    private

    def events
      JSON.parse(request.raw_post)
    end

    def signature_valid?
      Sendgrid::SignatureVerifier.new(
        payload: request.raw_post,
        signature: request.headers["X-Twilio-Email-Event-Webhook-Signature"],
        timestamp: request.headers["X-Twilio-Email-Event-Webhook-Timestamp"]
      ).valid?
    end
  end
end
