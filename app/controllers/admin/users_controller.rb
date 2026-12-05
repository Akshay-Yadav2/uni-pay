module Admin
  class UsersController < ApplicationController
    PERMITTED_ROLES = %w[student organizer merchant moderator].freeze

    include AdminOnly

    before_action :load_user, only: [ :edit, :update ]
    before_action :load_pending_user, only: :approve_campus

    def index
      @users = users_in_current_tenant.order(:name)
      @pending_users = pending_campus_requests.order(:name)
    end

    def approve_campus
      campus = @user.requested_tenant
      User.transaction do
        @user.update!(tenant: campus, requested_tenant: nil)
        AuditLog.record!("campus.approved", user: current_user, record: @user,
                         changes: { "tenant_id" => [ nil, campus.id ] })
      end
      redirect_to admin_users_path, notice: "Campus approved for #{@user.display_name}."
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
      User.active.where(tenant: current_user.tenant)
    end

    def pending_campus_requests
      users = User.active.where(tenant_id: nil).where.not(requested_tenant_id: nil)
      current_user.tenant ? users.where(requested_tenant: current_user.tenant) : users
    end

    def load_pending_user
      @user = pending_campus_requests.find_by(id: params[:id])
      return if @user

      redirect_to root_path, alert: "You are not authorized to approve that campus request."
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
