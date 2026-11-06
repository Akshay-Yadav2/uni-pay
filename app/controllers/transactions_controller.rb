class TransactionsController < ApplicationController
  before_action -> { require_sign_in("Please sign in to view your transaction history.") }

  # GET /wallet/transactions
  def index
    wallet = current_user.wallet || current_user.create_wallet!(balance: 0)
    @filter = params[:type]
    @any_entries = wallet.ledger_entries.exists?
    @entries = wallet.ledger_entries.of_type(@filter).newest_first
  end
end
