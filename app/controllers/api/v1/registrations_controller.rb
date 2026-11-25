module Api
  module V1
    class RegistrationsController < BaseController
      skip_before_action :require_api_sign_in

      def create
        registration = StudentRegistration.new(registration_params)

        if registration.save
          user = registration.user
          render json: { user: user_payload(user), token: ApiAccessToken.issue(user: user) }, status: :created
        else
          render_api_error(
            "Account could not be created",
            status: :unprocessable_content,
            code: "validation_failed",
            details: registration.user.errors.full_messages
          )
        end
      end

      private

      def registration_params
        params.require(:user).permit(:name, :email, :password, :password_confirmation, :tenant_id)
      end
    end
  end
end
