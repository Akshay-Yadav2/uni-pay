module Admin
  class WalletsController < ApplicationController
    before_action -> { require_sign_in("Please sign in to view that page.") }
    before_action :require_admin

    # GET /admin/wallets
    def index
      @wallets = Wallet.for_tenant(current_user.tenant).includes(:user).order("users.name")
    end

    # GET /admin/wallets/:id
    def show
      @wallet = Wallet.for_tenant(current_user.tenant).find_by(id: params[:id])

      if @wallet
        @recent_entries = @wallet.recent_entries
      else
        render :not_found, status: :not_found
      end
    end

    private

    def require_admin
      return if current_user.role == "admin"

      redirect_to wallet_path, alert: "You are not authorized to view that page."
    end
  end
end
