# Shared guard for merchant pages: only signed-in staff who are linked to a
# merchant get in. Everyone else is sent home, so a student can never reach a
# merchant's terminal or income figures.
module MerchantOnly
  extend ActiveSupport::Concern

  NOT_AUTHORIZED = "You are not authorized to access this page".freeze

  included do
    before_action -> { require_sign_in("Please sign in to use merchant tools.") }
    before_action :require_merchant_staff
  end

  private

  def require_merchant_staff
    return if current_user.merchant_staff?

    redirect_to root_path, alert: NOT_AUTHORIZED
  end
end
