# Stands in for StripeGateway so specs and scenarios never call Stripe. It answers with real
# Stripe::Checkout::Session objects, so the code under test reads them the same way.
class FakeStripeGateway
  CHECKOUT_URL = "https://checkout.stripe.com/c/pay/cs_test_vip".freeze

  attr_reader :created

  def initialize
    @created = []
    @sessions = {}
  end

  def create_checkout_session(params)
    @created << params
    Stripe::Checkout::Session.construct_from(id: "cs_test_vip", url: CHECKOUT_URL)
  end

  def retrieve_checkout_session(id)
    @sessions.fetch(id) { raise Stripe::InvalidRequestError.new("No such checkout.session: #{id}", "id") }
  end

  # Records what Stripe would report for a finished checkout.
  def add_session(id:, user:, payment_status: "paid", purpose: "vip_upgrade")
    @sessions[id] = self.class.session(id: id, user: user, payment_status: payment_status, purpose: purpose)
  end

  def self.session(id:, user:, payment_status: "paid", purpose: "vip_upgrade")
    Stripe::Checkout::Session.construct_from(
      id: id, object: "checkout.session", payment_status: payment_status,
      client_reference_id: user.id.to_s, amount_total: 199, currency: "usd",
      metadata: { purpose: purpose, user_id: user.id.to_s }
    )
  end

  # Records what Stripe would report for a finished "Add money" checkout.
  def add_top_up_session(id:, user:, dollars:, payment_status: "paid")
    @sessions[id] = self.class.top_up_session(id: id, user: user, dollars: dollars, payment_status: payment_status)
  end

  def self.top_up_session(id:, user:, dollars:, payment_status: "paid")
    Stripe::Checkout::Session.construct_from(
      id: id, object: "checkout.session", payment_status: payment_status,
      client_reference_id: user.id.to_s, amount_total: dollars * 100, currency: "usd",
      metadata: { purpose: "credit_top_up", user_id: user.id.to_s, credits: (dollars * 10).to_s }
    )
  end
end
