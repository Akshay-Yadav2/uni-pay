module Api
  module V1
    class SessionsController < BaseController
      rate_limit to: 10, within: 1.minute, only: :create, scope: "password_login",
                 with: -> { render_api_error("Too many login attempts. Try again in a minute.",
                                            status: :too_many_requests, code: "rate_limited") }

      skip_before_action :require_api_sign_in, only: :create

      def show
        render json: { user: user_payload(current_user) }
      end

      def create
        result, user = verify_sign_in(params[:netid].presence || params[:email].presence, params[:password])

        case result
        when :ok
          render json: { user: user_payload(user), token: ApiAccessToken.issue(user: user) }
        when :pending
          render_api_error("Campus approval pending", status: :forbidden, code: "campus_pending")
        else
          render_api_error(
            "NetID or password is incorrect",
            status: :unauthorized,
            code: "invalid_credentials"
          )
        end
      end

      def destroy
        current_user.increment!(:api_token_version)
        head :no_content
      end
    end
  end
end
