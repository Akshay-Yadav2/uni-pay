module Api
  module V1
    # OAuth 2.0 token endpoint (RFC 6749 section 4.3, resource owner password grant).
    # OAuth clients, including the Authorize button in Swagger UI, sign in here and get
    # the same JWT that POST /api/v1/session issues. Errors use the OAuth shape
    # ({ error:, error_description: }) instead of the API's ErrorResponse, as the RFC requires.
    class OauthTokensController < BaseController
      rate_limit to: 10, within: 1.minute, only: :create, scope: "password_login",
                 with: -> { render_oauth_error("slow_down", "Too many login attempts. Try again in a minute.",
                                              status: :too_many_requests) }

      skip_before_action :require_api_sign_in

      # POST /api/v1/oauth/token with grant_type=password&username=...&password=...
      def create
        response.headers["Cache-Control"] = "no-store"
        response.headers["Pragma"] = "no-cache"

        if params[:grant_type].blank? || params[:username].blank? || params[:password].blank?
          return render_oauth_error("invalid_request", "grant_type, username and password are required")
        end
        unless params[:grant_type] == "password"
          return render_oauth_error("unsupported_grant_type", "Only the password grant is supported")
        end

        # A bare NetID becomes NetID@nyu.edu; any other email domain is turned away
        # before the account is looked up.
        username = params[:username].to_s.strip.downcase
        if username.include?("@") && !username.match?(User::NYU_EMAIL_FORMAT)
          AuditLog.record!("auth.login_failed", user: nil, changes: { "email" => username })
          return render_oauth_error("invalid_grant", "Only nyu.edu accounts can sign in")
        end

        result, user = verify_sign_in(username, params[:password])
        case result
        when :ok
          render json: {
            access_token: ApiAccessToken.issue(user: user),
            token_type: "Bearer",
            expires_in: ApiAccessToken::LIFETIME.to_i
          }
        when :pending
          render_oauth_error("invalid_grant", "Campus approval pending")
        else
          render_oauth_error("invalid_grant", "NetID or password is incorrect")
        end
      end

      private

      def render_oauth_error(code, description, status: :bad_request)
        render json: { error: code, error_description: description }, status: status
      end
    end
  end
end
