module Api
  module V1
    class TransactionsController < BaseController
      # GET /api/v1/transactions
      def index
        history = TransactionHistory.new(current_wallet, filter: params[:type], page: params[:page])

        render json: {
          transactions: history.entries.map { |entry| ledger_entry_payload(entry) },
          page: history.page,
          next_page: history.next_page,
          previous_page: history.previous_page
        }
      end
    end
  end
end
