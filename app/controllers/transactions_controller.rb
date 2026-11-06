class TransactionsController < ApplicationController
  PER_PAGE = 25

  before_action -> { require_sign_in("Please sign in to view your transaction history.") }

  # GET /wallet/transactions
  def index
    wallet = current_user.wallet || current_user.create_wallet!(balance: 0)
    @filter = params[:type]
    @any_entries = wallet.ledger_entries.exists?

    matching = wallet.ledger_entries.of_type(@filter)
    page = [ params[:page].to_i, 1 ].max
    @entries = matching.newest_first.offset((page - 1) * PER_PAGE).limit(PER_PAGE)
    @previous_page = page - 1 if page > 1
    @next_page = page + 1 if matching.count > page * PER_PAGE
  end
end
