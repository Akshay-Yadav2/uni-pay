module Api
  module V1
    # Not inside an Api::V1::Admin module on purpose: that module would shadow the
    # website's Admin namespace (e.g. Admin::AuditLogsController) everywhere in Api::V1.
    class AdminWalletsController < BaseController
      before_action :require_admin

      # GET /api/v1/admin/wallets
      def index
        wallets = Wallet.campus_directory(current_user.tenant)

        render json: {
          campus: current_user.tenant&.name,
          wallets: wallets.map { |wallet| wallet_summary(wallet) }
        }
      end

      # GET /api/v1/admin/wallets/:id
      def show
        wallet = Wallet.for_tenant(current_user.tenant).find(params[:id])

        render json: {
          wallet: wallet_summary(wallet).merge(
            recent_transactions: wallet.recent_entries.map { |entry| ledger_entry_payload(entry) }
          )
        }
      end

      private

      def require_admin
        return if current_user.admin?

        render_api_error("Only campus admins can view student wallets.", status: :forbidden, code: "forbidden")
      end

      def wallet_summary(wallet)
        {
          id: wallet.id,
          name: wallet.user.display_name,
          email: wallet.user.email,
          balance: wallet.balance
        }
      end
    end
  end
end
