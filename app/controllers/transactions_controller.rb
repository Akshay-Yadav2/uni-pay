class TransactionsController < ApplicationController
  before_action -> { require_sign_in("Please sign in to view your transaction history.") }
  before_action :require_credit_sender

  # GET /wallet/transactions
  def index
    @history = TransactionHistory.new(current_wallet, filter: params[:type], page: params[:page])
  end
end
