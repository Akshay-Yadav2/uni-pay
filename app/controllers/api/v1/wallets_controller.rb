module Api
  module V1
    class WalletsController < BaseController
      # GET /api/v1/wallet
      def show
        render json: { wallet: wallet_json(current_user.wallet!) }
      end

      private

      def wallet_json(wallet)
        {
          balance: wallet.balance,
          formatted_balance: wallet.formatted_balance,
          tier: current_user.tier,
          tier_label: current_user.tier_label,
          daily_limit: wallet.daily_transfer_limit,
          remaining_daily_allowance: wallet.remaining_daily_allowance,
          daily_limit_reached: wallet.daily_limit_reached?,
          recent_transactions: wallet.recent_entries.map { |entry| ledger_entry_payload(entry) },
          more_transactions: wallet.more_entries_than_recent?
        }
      end
    end
  end
end
