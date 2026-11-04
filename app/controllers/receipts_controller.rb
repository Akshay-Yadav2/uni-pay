class ReceiptsController < ApplicationController
  before_action :authenticate_user!

  def index
    @transactions = current_user.transactions.includes(:receipts).order(created_at: :desc)
  end

  def create
    transaction = current_user.transactions.find(params[:transaction_id])

    if Receipt.resends_today_for(transaction) >= Receipt::MAX_RESENDS_PER_DAY
      redirect_to receipts_path, alert: "You have re-sent this receipt too many times today."
      return
    end

    receipt = Receipt.create!(
      payment_transaction: transaction,
      recipient_email: current_user.email,
      resend_count: 1
    )
    DeliverReceiptJob.perform_later(receipt.id)

    redirect_to receipts_path, notice: "Receipt sent to #{current_user.email}"
  end
end
