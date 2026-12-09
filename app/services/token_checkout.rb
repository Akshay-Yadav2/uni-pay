# Handles one scan at the merchant checkout terminal: checks the submitted code,
# finds the token on the merchant's own campus and redeems it. It reports what
# happened as a Result, so a controller only chooses how to show it: the HTML
# terminal reads the message, and the API also reads the failure code and the
# payment that was made.
class TokenCheckout
  # code is nil on success, otherwise one of :blank, :invalid_format, :not_found,
  # :expired, :cancelled, :already_redeemed or :insufficient_credits. payment is the completed
  # Transaction on success and nil on failure.
  Result = Struct.new(:success, :message, :code, :payment, keyword_init: true) do
    def success?
      success
    end
  end

  EXPIRED = "This code has expired. Ask the student for a new one.".freeze
  CANCELLED = "This code is no longer valid. Ask the student for a new one.".freeze

  # cashier is the staff account at the terminal; the payment goes into its wallet.
  def initialize(merchant:, code:, cashier: nil)
    @merchant = merchant
    @cashier = cashier
    @code = code.to_s.strip
  end

  def call
    return failure(:blank, "Enter a token code.") if @code.empty?
    return failure(:invalid_format, "Invalid QR format.") unless RedemptionToken.well_formed?(@code)

    token = RedemptionToken.for_tenant(@merchant.tenant).find_by_code(@code)
    return failure(:not_found, "Token not found.") if token.nil?
    return failure(:expired, EXPIRED) if token.expired? && !token.redeemed?
    return failure(:cancelled, CANCELLED) if token.cancelled?

    payment = token.redeem!(merchant: @merchant, cashier: @cashier)
    Result.new(success: true, message: "Token successfully redeemed.", payment: payment)
  rescue RedemptionToken::AlreadyRedeemed
    failure(:already_redeemed, "Token already redeemed.")
  rescue RedemptionToken::NoLongerValid
    failure(:expired, EXPIRED)
  rescue Transaction::InsufficientCredits
    failure(:insufficient_credits, "Student does not have enough credits.")
  end

  private

  def failure(code, message)
    Result.new(success: false, message: message, code: code)
  end
end
