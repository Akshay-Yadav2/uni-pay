class WalletsController < ApplicationController
  before_action -> { require_sign_in("Please sign in to view your wallet.") }

  # GET /wallet
  def show
    @wallet = current_wallet
    @recent_entries = @wallet.recent_entries
    @merchants = Merchant.where(tenant: current_user.tenant).order(:name)
    @email_suppressed = SuppressedEmail.suppressed?(current_user.email)
  end
end
