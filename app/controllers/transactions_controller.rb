class TransactionsController < ApplicationController
  before_action -> { require_sign_in("Please sign in to view your transaction history.") }

  # GET /wallet/transactions
  def index
  end
end
