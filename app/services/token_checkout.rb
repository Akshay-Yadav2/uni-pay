# Handles one scan at the merchant checkout terminal: checks the submitted code,
# finds the token on the merchant's own campus and redeems it. It reports what
# happened as a Result, so the controller only chooses between a redirect and an
# error page.
class TokenCheckout
  Result = Struct.new(:success, :message, keyword_init: true) do
    def success?
      success
    end
  end

  def initialize(merchant:, code:)
    @merchant = merchant
    @code = code.to_s.strip
  end

  def call
    return failure("Invalid QR format.") unless RedemptionToken.well_formed?(@code)

    token = RedemptionToken.for_tenant(@merchant.tenant).find_by(code: @code)
    return failure("Token not found.") if token.nil?

    token.redeem!(merchant: @merchant)
    Result.new(success: true, message: "Token successfully redeemed.")
  rescue RedemptionToken::AlreadyRedeemed
    failure("Token already redeemed.")
  rescue Transaction::InsufficientCredits
    failure("Student does not have enough credits.")
  end

  private

  def failure(message)
    Result.new(success: false, message: message)
  end
end
