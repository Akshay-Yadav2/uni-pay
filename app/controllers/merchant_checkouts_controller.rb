class MerchantCheckoutsController < ApplicationController
  before_action -> { require_sign_in("Please sign in to use the checkout terminal.") }
  before_action :require_merchant_staff

  # GET /merchant_checkout/new
  def new
  end

  # POST /merchant_checkout
  def create
    token = RedemptionToken.find_by!(code: params[:token_code])
    Transaction.redeem!(user: token.user, merchant: current_user.merchant, amount: token.amount)

    redirect_to new_merchant_checkout_path, notice: "Token successfully redeemed."
  end

  private

  def require_merchant_staff
    return if current_user.merchant_staff?

    redirect_to root_path, alert: "You are not authorized to access this page"
  end
end
