# The two Stripe calls the VIP card upgrade needs, behind one small object so the specs can
# swap in a fake. Reads STRIPE_SECRET_KEY; without it card payments are simply off.
class StripeGateway
  def self.default
    key = ENV["STRIPE_SECRET_KEY"].presence
    key && new(Stripe::StripeClient.new(key))
  end

  def initialize(client)
    @client = client
  end

  def create_checkout_session(params)
    @client.v1.checkout.sessions.create(params)
  end

  def retrieve_checkout_session(id)
    @client.v1.checkout.sessions.retrieve(id)
  end
end
