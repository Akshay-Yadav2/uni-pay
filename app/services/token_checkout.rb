# Handles one scan at the merchant checkout terminal: checks the submitted code,
# finds the token on the merchant's own campus and redeems it. It reports what
# happened as a Result, so a controller only chooses how to show it: the HTML
# terminal reads the message, and the API also reads the failure code and the
# payment that was made.
class TokenCheckout
  # code is nil on success, otherwise one of :invalid_format, :not_found,
  # :already_redeemed or :insufficient_credits. payment is the completed
  # Transaction on success and nil on failure.
  Result = Struct.new(:success, :message, :code, :payment, keyword_init: true) do
    def success?
      success
    end
  end

  def initialize(merchant:, code:)
    @merchant = merchant
    @code = code.to_s.strip
  end

  def call
    return failure(:invalid_format, "Invalid QR format.") unless RedemptionToken.well_formed?(@code)

    token = RedemptionToken.for_tenant(@merchant.tenant).find_by(code: @code)
    return failure(:not_found, "Token not found.") if token.nil?

    payment = token.redeem!(merchant: @merchant)
    Result.new(success: true, message: "Token successfully redeemed.", payment: payment)
  rescue RedemptionToken::AlreadyRedeemed
    failure(:already_redeemed, "Token already redeemed.")
  rescue Transaction::InsufficientCredits
    failure(:insufficient_credits, "Student does not have enough credits.")
  end

  private

  def failure(code, message)
    Result.new(success: false, message: message, code: code)
  end
end
