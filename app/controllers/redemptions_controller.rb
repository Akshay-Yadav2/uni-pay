class RedemptionsController < ApplicationController
  before_action :require_redemption_sign_in
  before_action :require_credit_holder
  before_action :load_merchant

  def new; end

  def create
    transaction = Transaction.redeem!(user: current_user, merchant: @merchant, amount: redemption_params[:amount])
    ReceiptIssuer.new(transaction).call

    redirect_to receipts_path, notice: "Redeemed #{transaction.amount} credits at #{@merchant.name}"
  rescue Transaction::InsufficientCredits
    flash.now[:alert] = "You do not have enough credits for that redemption."
    render :new, status: :unprocessable_entity
  end

  private

  def require_redemption_sign_in
    require_sign_in("Please sign in to redeem credits.")
  end

  def load_merchant
    @merchant = Merchant.find(params[:merchant_id])
  end

  def redemption_params
    params.fetch(:redemption, {}).permit(:amount)
  end
end
