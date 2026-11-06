class MerchantCheckoutsController < ApplicationController
  include MerchantOnly

  # GET /merchant_checkout/new
  def new
  end

  # POST /merchant_checkout
  def create
    result = TokenCheckout.new(merchant: current_merchant, code: params[:token_code]).call

    if result.success?
      redirect_to new_merchant_checkout_path, notice: result.message
    else
      flash.now[:alert] = result.message
      render :new, status: :unprocessable_content
    end
  end
end
