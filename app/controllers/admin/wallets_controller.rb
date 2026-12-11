module Admin
  class WalletsController < ApplicationController
    include AdminCampusFilter

    before_action -> { require_sign_in("Please sign in to view that page.") }
    before_action :require_admin

    # GET /admin/wallets
    def index
      @campus_filter = campus_filter
      @wallets = campus_filter.wallets
    end

    # GET /admin/wallets/:id
    def show
      @wallet = Wallet.includes(:user).find_by(id: params[:id])

      if @wallet
        @recent_entries = @wallet.recent_entries
      else
        render :not_found, status: :not_found
      end
    end

    private

    def require_admin
      return if current_user.admin?

      redirect_to wallet_path, alert: "You are not authorized to view that page."
    end
  end
end
