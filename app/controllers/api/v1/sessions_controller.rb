module Api
  module V1
    class SessionsController < BaseController
      skip_before_action :require_api_sign_in

      def show
        if current_user
          render json: { user: user_payload(current_user) }
        else
          render_api_error("Sign in required", status: :unauthorized, code: "unauthorized")
        end
      end

      def create
        identity = params[:netid].presence || params[:email].presence
        email = identity.to_s.include?("@") ? identity : "#{identity}@nyu.edu"
        user = User.find_by(email: email.downcase)

        if user&.authenticate(params[:password].to_s)
          reset_session
          session[:user_id] = user.id
          render json: { user: user_payload(user) }
        else
          render_api_error(
            "NetID or password is incorrect",
            status: :unauthorized,
            code: "invalid_credentials"
          )
        end
      end

      def destroy
        reset_session
        head :no_content
      end
    end
  end
end
