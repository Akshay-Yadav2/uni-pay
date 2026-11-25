# Shared guard for admin pages: anyone else is sent home, and the attempt is
# written to the audit log so admins can see who tried.
module AdminOnly
  extend ActiveSupport::Concern

  NOT_AUTHORIZED = "You are not authorized to access this page".freeze

  included do
    before_action -> { require_sign_in("Please sign in to view that page.") }
    before_action :require_admin
  end

  private

  def require_admin
    return if allowed_on_admin_page?

    AuditLog.create!(user: current_user, event: "authorization.denied",
                     record_type: controller_name.classify, ip_address: request.remote_ip)
    redirect_to root_path, alert: NOT_AUTHORIZED
  end

  # Pages that moderators may also use override this.
  def allowed_on_admin_page?
    current_user.admin?
  end
end
