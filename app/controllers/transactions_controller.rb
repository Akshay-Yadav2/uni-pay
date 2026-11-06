class TransactionsController < ApplicationController
  before_action -> { require_sign_in("Please sign in to view your transaction history.") }

  # GET /wallet/transactions
  def index
    wallet = current_user.wallet || current_user.create_wallet!(balance: 0)
    @history = TransactionHistory.new(wallet, filter: params[:type], page: params[:page])
  end
end
