class WalletsController < ApplicationController
  before_action :require_sign_in

  # GET /wallet
  def show
    @wallet = current_user.wallet || current_user.create_wallet!(balance: 0)
  end

  private

  # current_user is provided by the authentication (sign up / log in) feature.
  def require_sign_in
    return if current_user.present?

    redirect_to new_user_session_path, alert: "Please sign in to view your wallet."
  end
end
