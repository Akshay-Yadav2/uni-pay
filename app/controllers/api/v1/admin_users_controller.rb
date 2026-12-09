module Api
  module V1
    # API twin of the website's Admin::UsersController: campus admins list their users,
    # change roles, plans and shops, and approve campus requests. Kept out of an Api::V1::Admin module so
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

      # PATCH /api/v1/admin/users/:id with { user: { role: "moderator", tier: "free", merchant_id: 3 } }
      # Any of the three; what is left out stays as it is.
      def update
        user = users_in_current_tenant.find(params[:id])
        changes = params.require(:user).permit(:role, :tier, :merchant_id).to_h.symbolize_keys
        change = AdminUserChange.new(user: user, admin: current_user, ip_address: request.remote_ip, **changes)
        return render_validation_error(change.error) unless change.call

        render json: { user: admin_user_payload(user) }
      end

      # POST /api/v1/admin/users/:id/approve_campus
      def approve_campus
        user = pending_campus_requests.find(params[:id])
        user.approve_campus!(by: current_user)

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
        render_api_error("The user could not be changed", status: :unprocessable_entity,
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
          requested_campus: user.requested_tenant&.name,
          shop: user.merchant&.name
        }
      end
    end
  end
end
