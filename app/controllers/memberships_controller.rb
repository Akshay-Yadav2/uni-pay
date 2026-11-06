class MembershipsController < ApplicationController
  before_action -> { require_sign_in("Please sign in to manage your membership.") }

  # GET /membership
  def show
  end

  # POST /membership/upgrade
  def upgrade
    if current_user.upgrade_to_vip!(ip_address: request.remote_ip)
      redirect_to membership_path, notice: "Welcome to NYU Violet VIP"
    else
      redirect_to membership_path, alert: "You need #{User::VIP_UPGRADE_COST} credits to upgrade to VIP"
    end
  end
end
