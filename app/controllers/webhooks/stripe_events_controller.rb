module Webhooks
  # Stripe calls this after a Checkout finishes, so a student who paid for VIP or added money
  # gets it even if they never come back to the success page.
  class StripeEventsController < ActionController::API
    def create
      event = verified_event
      unless event
        AuditLog.create!(event: "stripe_webhook_rejected", ip_address: request.remote_ip)
        return head :bad_request
      end

      if event.type == "checkout.session.completed"
        # Each one ignores checkouts that are not its own.
        VipCardCheckout.new(gateway: nil).fulfill(event.data.object, ip_address: request.remote_ip)
        CardTopUp.new(gateway: nil).fulfill(event.data.object)
      end
      head :ok
    end

    private

    # nil unless the payload is signed with our webhook secret. With no secret set, nothing is
    # trusted: an empty key would let anyone sign their own events.
    def verified_event
      secret = VipCardCheckout.webhook_secret
      return nil if secret.blank?

      Stripe::Webhook.construct_event(request.raw_post, request.headers["Stripe-Signature"].to_s, secret)
    rescue JSON::ParserError, Stripe::SignatureVerificationError
      nil
    end
  end
end
