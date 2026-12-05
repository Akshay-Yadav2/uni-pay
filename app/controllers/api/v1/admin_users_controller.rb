module Api
  module V1
    # API twin of the website's Admin::UsersController: campus admins list their users,
    # change roles and approve campus requests. Kept out of an Api::V1::Admin module so
    # it does not shadow the website's Admin namespace (see AdminWalletsController).
    class AdminUsersController < BaseController
      before_action -> { require_api_role(current_user.admin?) }

      # GET /api/v1/admin/users
      def index
        render json: {
          campus: current_user.tenant&.name,
          users: users_in_current_tenant.order(:name).map { |user| admin_user_payload(user) },
          pending_campus_requests: pending_campus_requests.order(:name).map { |user| admin_user_payload(user) }
        }
      end

      # PATCH /api/v1/admin/users/:id with { user: { role: "moderator" } }
      def update
        user = users_in_current_tenant.find(params[:id])
        requested_role = params.require(:user).require(:role).to_s

        if user.admin? || requested_role == "admin"
          return render_validation_error("Role cannot be assigned or modified by campus administrators")
        end
        unless ::Admin::UsersController::PERMITTED_ROLES.include?(requested_role)
          return render_validation_error("Role is not a permitted role")
        end

        previous_role = user.role
        user.update!(role: requested_role)
        AuditLog.create!(user: current_user, event: "role.changed", ip_address: request.remote_ip,
                         record_type: "User", record_id: user.id,
                         audited_changes: { "role" => [ previous_role, user.role ] })

        render json: { user: admin_user_payload(user) }
      end

      # POST /api/v1/admin/users/:id/approve_campus
      def approve_campus
        user = pending_campus_requests.find(params[:id])
        campus = user.requested_tenant

        User.transaction do
          user.update!(tenant: campus, requested_tenant: nil)
          AuditLog.record!("campus.approved", user: current_user, record: user,
                           changes: { "tenant_id" => [ nil, campus.id ] })
        end

        render json: { user: admin_user_payload(user) }
      end

      private

      def users_in_current_tenant
        User.active.where(tenant: current_user.tenant)
      end

      def pending_campus_requests
        users = User.active.where(tenant_id: nil).where.not(requested_tenant_id: nil)
        current_user.tenant ? users.where(requested_tenant: current_user.tenant) : users
      end

      def render_validation_error(message)
        render_api_error("The role could not be changed", status: :unprocessable_entity,
                         code: "validation_failed", details: [ message ])
      end

      def admin_user_payload(user)
        {
          id: user.id,
          name: user.display_name,
          email: user.email,
          role: user.role,
          tier: user.tier,
          campus: user.tenant&.name,
          requested_campus: user.requested_tenant&.name
        }
      end
    end
  end
end
