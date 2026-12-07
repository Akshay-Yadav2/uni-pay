# Pays for NYU Violet VIP by card with Stripe Checkout, the other way to upgrade besides
# spending credits (User#upgrade_to_vip).
#
#   start   creates the Checkout page and returns its URL to send the student to
#   finish  runs when Stripe sends the student back, and checks the payment with Stripe
#   fulfill does the upgrade for a paid checkout; the webhook calls it too, so a student
#           who closes the tab after paying still gets VIP
class VipCardCheckout
  PRICE_CENTS = 199
  PURPOSE = "vip_upgrade".freeze

  class << self
    # Specs set these; otherwise they come from the environment.
    attr_writer :gateway, :webhook_secret

    def gateway
      @gateway || StripeGateway.default
    end

    def webhook_secret
      @webhook_secret || ENV["STRIPE_WEBHOOK_SECRET"].presence
    end
  end

  def initialize(gateway: self.class.gateway)
    @gateway = gateway
  end

  def available?
    !@gateway.nil?
  end

  def start(user:, success_url:, cancel_url:)
    # No customer_email: a pre-filled email that is saved to Stripe Link makes Checkout jump
    # straight into Link's sign-in code, hiding the other ways to pay. The student is matched
    # by client_reference_id, not email.
    session = @gateway.create_checkout_session(
      mode: "payment",
      client_reference_id: user.id.to_s,
      metadata: { purpose: PURPOSE, user_id: user.id.to_s },
      line_items: [
        { quantity: 1, price_data: { currency: "usd", unit_amount: PRICE_CENTS, product_data: { name: "NYU Violet VIP" } } }
      ],
      success_url: success_url,
      cancel_url: cancel_url
    )
    session.url
  end

  # True once the student is VIP. False if card payments are off, Stripe does not know the
  # checkout, it is not paid yet, or it belongs to another student.
  def finish(session_id:, user:, ip_address:)
    return false unless available? && session_id.present?

    session = @gateway.retrieve_checkout_session(session_id)
    return false unless session.client_reference_id.to_s == user.id.to_s

    fulfill(session, ip_address: ip_address)
  rescue Stripe::InvalidRequestError
    false
  end

  def fulfill(session, ip_address:)
    return false unless session.payment_status == "paid" && session.metadata&.[](:purpose) == PURPOSE

    user = User.find_by(id: session.client_reference_id)
    return false unless user

    user.upgrade_to_vip_by_card(stripe_session_id: session.id, ip_address: ip_address)
  end
end
