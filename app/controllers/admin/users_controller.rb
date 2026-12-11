module Admin
  class UsersController < ApplicationController
    PERMITTED_ROLES = AdminUserChange::PERMITTED_ROLES

    include AdminOnly
    include AdminCampusFilter

    before_action :load_user, only: [ :edit, :update ]
    before_action :load_pending_user, only: :approve_campus

    # Starts on the admin's own campus; ?campus=<id> or ?campus=all switches it.
    def index
      @campus_filter = campus_filter
      @users = campus_filter.users(User.active).includes(:tenant).order(:name)
      @pending_users = campus_filter.campus_requests(pending_campus_requests).includes(:requested_tenant).order(:name)
      @other_campus_request_count = pending_campus_requests.count - @pending_users.size
    end

    def approve_campus
      @user.approve_campus!(by: current_user)
      redirect_to admin_users_path, notice: "Campus approved for #{@user.display_name}."
    end

    def edit
    end

    # Role, plan (Free or VIP) and, for merchants, the shop they work at.
    def update
      change = AdminUserChange.new(user: @user, admin: current_user, ip_address: request.remote_ip,
                                   **user_change_params)

      if change.call
        redirect_to admin_users_path, notice: change.notice
      else
        @user.errors.add(:base, change.error)
        render :edit, status: :unprocessable_content
      end
    end

    private

    def load_pending_user
      @user = pending_campus_requests.find_by(id: params[:id])
      return if @user

      redirect_to root_path, alert: "You are not authorized to approve that campus request."
    end

    def load_user
      @user = User.active.find_by(id: params[:id])
      return if @user

      redirect_to root_path, alert: "You are not authorized to manage that user."
    end

    def user_change_params
      params.require(:user).permit(:role, :tier, :merchant_id).to_h.symbolize_keys
    end
  end
end
