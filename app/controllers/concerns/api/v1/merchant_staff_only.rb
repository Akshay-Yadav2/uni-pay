# API counterpart of MerchantOnly: only staff who are linked to a merchant may use
# these endpoints. Signing in is already checked by Api::V1::BaseController (401),
# so this guard only has to answer 403 for everyone else.
module Api
  module V1
    module MerchantStaffOnly
      extend ActiveSupport::Concern

      included do
        before_action :require_merchant_staff
      end

      private

      # The merchant the signed-in staff member works for.
      def current_merchant
        current_user.merchant
      end

      def require_merchant_staff
        return if current_user.merchant_staff?

        render_api_error("You are not authorized to access this resource", status: :forbidden, code: "forbidden")
      end
    end
  end
end
