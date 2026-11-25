module Api
  module V1
    class SessionsController < BaseController
      skip_before_action :require_api_sign_in, only: :create

      def show
        render json: { user: user_payload(current_user) }
      end

      def create
        identity = (params[:netid].presence || params[:email].presence).to_s.strip.downcase
        email = identity.include?("@") ? identity : "#{identity}@nyu.edu"
        user = User.find_by(email: email)

        if user&.authenticate(params[:password].to_s)
          if user.campus_approval_pending?
            AuditLog.record!("auth.login_pending", user: user)
            render_api_error("Campus approval pending", status: :forbidden, code: "campus_pending")
            return
          end

          AuditLog.record!("auth.login", user: user)
          render json: { user: user_payload(user), token: ApiAccessToken.issue(user: user) }
        else
          AuditLog.record!("auth.login_failed", user: user,
                           changes: user ? {} : { "email" => identity })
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
