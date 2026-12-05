
class DashboardsController < ApplicationController
  before_action -> { require_sign_in("Please log in to view your dashboard.", allow_pending: true) }

  HOME_ACTIVITY_LIMIT = 3

  def show
    return if current_user.campus_approval_pending?

    @wallet = current_wallet
    @recent_entries = @wallet.recent_entries(HOME_ACTIVITY_LIMIT)
  end
end
