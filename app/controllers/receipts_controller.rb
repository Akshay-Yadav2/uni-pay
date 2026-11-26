class ReceiptsController < ApplicationController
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
    result = ReceiptResend.new(transaction).call

    if result.outcome == :queued
      redirect_to receipts_path, notice: "Receipt sent to #{current_user.email}"
    else
      redirect_to receipts_path, alert: ReceiptResend::MESSAGES.fetch(result.outcome)
    end
  end

  private

  def require_receipt_sign_in
    require_sign_in("Please sign in to view your receipts.")
  end
end
