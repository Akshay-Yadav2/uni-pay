class MerchantCheckoutsController < ApplicationController
  include MerchantOnly

  # GET /merchant_checkout/new
  def new
  end

  # POST /merchant_checkout
  def create
    code = params[:token_code].to_s.strip
    return reject_scan("Invalid QR format.") unless RedemptionToken.well_formed?(code)

    token = RedemptionToken.for_tenant(current_merchant.tenant).find_by(code: code)
    return reject_scan("Token not found.") if token.nil?

    token.redeem!(merchant: current_merchant)
    redirect_to new_merchant_checkout_path, notice: "Token successfully redeemed."
  rescue RedemptionToken::AlreadyRedeemed
    reject_scan("Token already redeemed.")
  rescue Transaction::InsufficientCredits
    reject_scan("Student does not have enough credits.")
  end

  private

  def reject_scan(message)
    flash.now[:alert] = message
    render :new, status: :unprocessable_content
  end
end
