class MerchantCheckoutsController < ApplicationController
  include MerchantOnly

  # GET /merchant_checkout/new
  def new
  end

  # POST /merchant_checkout
  def create
    token = RedemptionToken.find_by!(code: params[:token_code])
    token.redeem!(merchant: current_user.merchant)

    redirect_to new_merchant_checkout_path, notice: "Token successfully redeemed."
  end
end
