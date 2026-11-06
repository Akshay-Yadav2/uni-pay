
class DashboardsController < ApplicationController
  before_action -> { require_sign_in("Please log in to view your dashboard.") }

  def show
  end
end
