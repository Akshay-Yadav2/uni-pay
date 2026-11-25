
class DashboardsController < ApplicationController
  before_action -> { require_sign_in("Please log in to view your dashboard.", allow_pending: true) }

  def show
  end
end
