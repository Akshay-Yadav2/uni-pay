# Pay in store: the student makes a one-time code for an amount of credits and shows it, or
# its QR code, at a campus shop. The shop types or scans it on the checkout terminal
# (MerchantCheckoutsController), which takes the payment.
class PayInStoreController < ApplicationController
  before_action -> { require_sign_in("Please sign in to pay in store.") }
  before_action :require_credit_holder

  # GET /pay-in-store
  def show
    @token = RedemptionToken.latest_for(current_user)
  end

  # POST /pay-in-store
  def create
    @token = RedemptionToken.issue(user: current_user, amount: params[:amount])

    if @token.persisted?
      redirect_to pay_in_store_path
    else
      @errors = @token.errors.full_messages
      @token = nil
      render :show, status: :unprocessable_content
    end
  end

  # DELETE /pay-in-store
  def destroy
    current_user.redemption_tokens.where(status: "unused").update_all(status: "cancelled", updated_at: Time.current)
    redirect_to pay_in_store_path, notice: "Code cancelled."
  end
end
