class ReceiptsController < ApplicationController
  RESEND_CAP_MESSAGE = "You have re-sent this receipt too many times today.".freeze

  before_action :require_receipt_sign_in

  # Asking for somebody else's receipt is a 404, not a 500: the controller says
  # so itself rather than leaning on the exception middleware, which Capybara
  # re-raises instead of rendering.
  rescue_from ActiveRecord::RecordNotFound do
    head :not_found
  end

  def index
    @transactions = current_user.transactions.includes(:merchant, :receipts).order(created_at: :desc)
  end

  def create
    transaction = current_user.transactions.find(params[:transaction_id])

    return redirect_to(receipts_path, alert: RESEND_CAP_MESSAGE) unless Receipt.resend_allowed_for?(transaction)

    ReceiptIssuer.new(transaction, resend: true).call
    redirect_to receipts_path, notice: "Receipt sent to #{current_user.email}"
  end

  private

  def require_receipt_sign_in
    require_sign_in("Please sign in to view your receipts.")
  end
end
