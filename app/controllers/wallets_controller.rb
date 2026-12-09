class WalletsController < ApplicationController
  before_action -> { require_sign_in("Please sign in to view your wallet.") }
  before_action :require_credit_sender

  # GET /wallet
  def show
    @wallet = current_wallet
    @recent_entries = @wallet.recent_entries
    @recent_transfers = Transfer.where(status: "completed")
                                .where("sender_id = :id OR recipient_id = :id", id: current_user.id)
                                .includes(:sender, :recipient, :disputes)
                                .order(created_at: :desc).limit(5)
    @merchants = Merchant.where(tenant: current_user.tenant).order(:name)
    @email_suppressed = SuppressedEmail.suppressed?(current_user.email)
  end
end
