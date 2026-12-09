class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  # Images that emails load are left out: mail providers fetch them through
  # proxies that name themselves as old browsers.
  allow_browser versions: :modern, unless: :email_image_request?

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  helper_method :current_user

  before_action { Current.ip_address = request.remote_ip }

  private

  def email_image_request?
    false
  end

  def current_user
    @current_user ||= User.active.find_by(id: session[:user_id]) if session[:user_id]
  end

  # The signed-in student's wallet, created empty the first time it is needed.
  def current_wallet
    @current_wallet ||= current_user.wallet!
  end

  # Money pages a moderator never uses, and buying pages an admin never uses.
  def require_credit_holder
    return if current_user.nil? || current_user.holds_credits?

    redirect_to dashboard_path, alert: "#{current_user.role_name} accounts don't spend credits."
  end

  # Sending credits and the wallet: everyone but moderators.
  def require_credit_sender
    return if current_user.nil? || current_user.can_send_credits?

    redirect_to dashboard_path, alert: "#{current_user.role_name} accounts don't hold credits."
  end

  def require_sign_in(message, allow_pending: false)
    if current_user.nil?
      redirect_to login_path, alert: message
    elsif current_user.campus_approval_pending? && !allow_pending
      redirect_to dashboard_path, alert: "Your campus has not approved your account yet."
    end
  end
end
