module Admin
  class UsersController < ApplicationController
    PERMITTED_ROLES = %w[student organizer merchant moderator].freeze

    include AdminOnly

    before_action :load_user, only: [ :edit, :update ]

    def index
      @users = users_in_current_tenant.order(:name)
    end

    def edit
    end

    def update
      requested_role = requested_role_param

      if @user.admin? || requested_role == "admin"
        @user.errors.add(:role, "cannot be assigned or modified by campus administrators")
        return render :edit, status: :unprocessable_content
      end

      unless PERMITTED_ROLES.include?(requested_role)
        @user.errors.add(:role, "is not a permitted role")
        return render :edit, status: :unprocessable_content
      end

      previous_role = @user.role
      if @user.update(role: requested_role)
        AuditLog.create!(user: current_user, event: "role.changed", ip_address: request.remote_ip,
                         record_type: "User", record_id: @user.id,
                         audited_changes: { "role" => [ previous_role, @user.role ] })
        redirect_to admin_users_path, notice: "User role was successfully updated."
      else
        render :edit, status: :unprocessable_content
      end
    end

    private

    def users_in_current_tenant
      User.where(tenant: current_user.tenant)
    end

    def load_user
      @user = users_in_current_tenant.find_by(id: params[:id])
      return if @user

      redirect_to root_path, alert: "You are not authorized to manage that user."
    end

    def requested_role_param
      params.require(:user).fetch(:role).to_s
    end
  end
end
