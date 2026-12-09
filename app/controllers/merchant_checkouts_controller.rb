class MerchantCheckoutsController < ApplicationController
  include MerchantOnly

  before_action :load_todays_payments

  # GET /merchant_checkout/new
  def new
  end

  # POST /merchant_checkout
  def create
    result = TokenCheckout.new(merchant: current_merchant, code: params[:token_code], cashier: current_user).call

    if result.success?
      payment = result.payment
      redirect_to new_merchant_checkout_path,
                  notice: "#{result.message} #{payment.amount} credits from #{payment.user.display_name}."
    else
      flash.now[:alert] = result.message
      render :new, status: :unprocessable_content
    end
  end

  private

  # Payments this shop took today (campus time), newest first, listed under the terminal.
  def load_todays_payments
    time_zone = ActiveSupport::TimeZone[current_merchant.tenant.time_zone.to_s] || Time.zone
    @time_zone = time_zone
    @todays_payments = current_merchant.transactions.completed.includes(:user)
                                       .where(created_at: time_zone.now.all_day).order(created_at: :desc)
  end
end
