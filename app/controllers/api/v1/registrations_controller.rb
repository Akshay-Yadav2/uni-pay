module Api
  module V1
    class RegistrationsController < BaseController
      rate_limit to: 10, within: 1.minute, only: :create, scope: "signup",
                 with: -> { render_api_error("Too many signup attempts. Try again in a minute.",
                                            status: :too_many_requests, code: "rate_limited") }

      skip_before_action :require_api_sign_in

      def create
        registration = StudentRegistration.new(registration_params)

        if registration.save
          user = registration.user
          render json: { user: user_payload(user), status: "pending_campus_approval" }, status: :created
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
