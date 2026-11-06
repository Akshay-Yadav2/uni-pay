class MerchantCheckoutsController < ApplicationController
  include MerchantOnly

  # GET /merchant_checkout/new
  def new
  end

  # POST /merchant_checkout
  def create
    token = RedemptionToken.find_by!(code: params[:token_code])
    Transaction.redeem!(user: token.user, merchant: current_user.merchant, amount: token.amount)

    redirect_to new_merchant_checkout_path, notice: "Token successfully redeemed."
  end
end
