# "Add money": buys credits by card with Stripe Checkout, at $1 = 10 credits. Works like
# VipCardCheckout and uses the same Stripe gateway.
#
#   start   creates the Checkout page and returns its URL to send the student to
#   finish  runs when Stripe sends the student back, and checks the payment with Stripe
#   fulfill adds the credits for a paid checkout; the webhook calls it too, so a student
#           who closes the tab after paying still gets them (but never twice)
class CardTopUp
  CREDITS_PER_DOLLAR = 10
  PRESET_DOLLARS = [ 5, 10, 20 ].freeze
  DEFAULT_DOLLARS = 10
  MIN_DOLLARS = 1
  MAX_DOLLARS = 50
  PURPOSE = "credit_top_up".freeze

  def self.credits_for(dollars)
    dollars * CREDITS_PER_DOLLAR
  end

  # Whole dollars from $1 to $50 as an Integer, or nil for anything else.
  def self.dollars_from(input)
    text = input.to_s.strip
    return nil unless text.match?(/\A\d+\z/)

    dollars = text.to_i
    dollars if dollars.between?(MIN_DOLLARS, MAX_DOLLARS)
  end

  def initialize(gateway: VipCardCheckout.gateway)
    @gateway = gateway
  end

  def available?
    !@gateway.nil?
  end

  def start(user:, dollars:, success_url:, cancel_url:)
    raise ArgumentError, "amount must be $#{MIN_DOLLARS} to $#{MAX_DOLLARS}" unless self.class.dollars_from(dollars) == dollars

    credits = self.class.credits_for(dollars)
    # No customer_email: a pre-filled email that is saved to Stripe Link makes Checkout jump
    # straight into Link's sign-in code, hiding the other ways to pay. The student is matched
    # by client_reference_id, not email.
    session = @gateway.create_checkout_session(
      mode: "payment",
      client_reference_id: user.id.to_s,
      metadata: { purpose: PURPOSE, user_id: user.id.to_s, credits: credits.to_s },
      line_items: [
        { quantity: 1, price_data: { currency: "usd", unit_amount: dollars * 100, product_data: { name: "Uni Pay credits (#{credits})" } } }
      ],
      success_url: success_url,
      cancel_url: cancel_url
    )
    session.url
  end

  # The credits added, or nil if card payments are off, Stripe does not know the checkout,
  # it is not paid yet, or it belongs to another student.
  def finish(session_id:, user:)
    return nil unless available? && session_id.present?

    session = @gateway.retrieve_checkout_session(session_id)
    return nil unless session.client_reference_id.to_s == user.id.to_s

    fulfill(session)
  rescue Stripe::InvalidRequestError
    nil
  end

  # Credits follow what Stripe says was paid, not what the page asked for.
  def fulfill(session)
    return nil unless session.payment_status == "paid" && session.metadata&.[](:purpose) == PURPOSE

    dollars = session.amount_total.to_i / 100
    return nil unless dollars.positive?

    user = User.find_by(id: session.client_reference_id)
    return nil unless user

    user.wallet!.add_card_top_up!(self.class.credits_for(dollars), dollars: dollars, stripe_session_id: session.id)
  end
end
