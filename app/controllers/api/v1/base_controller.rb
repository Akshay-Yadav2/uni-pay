module Api
  module V1
    class BaseController < ApplicationController
      rescue_from ActionController::ParameterMissing, with: :render_parameter_missing
      rescue_from ActiveRecord::RecordInvalid, with: :render_record_invalid
      rescue_from ActiveRecord::RecordNotFound, with: :render_record_not_found

      skip_forgery_protection
      before_action :require_api_sign_in

      protected

      def render_api_error(message, status:, code: nil, details: nil)
        error = {
          code: code || status.to_s,
          message: message
        }
        error[:details] = details if details.present?

        render json: { error: error }, status: status
      end

      # Turns away signed in users without the right role, and logs the attempt
      # the same way the admin pages do.
      def require_api_role(allowed)
        return if allowed

        AuditLog.create!(user: current_user, event: "authorization.denied",
                         record_type: controller_name.classify, ip_address: request.remote_ip)
        render_api_error("You are not authorized to access this resource", status: :forbidden, code: "forbidden")
      end

      # Checks a NetID (or NYU email) and password for the session and OAuth token
      # endpoints, and writes the audit entry. Returns [:ok | :pending | :invalid, user].
      def verify_sign_in(identity, password)
        identity = identity.to_s.strip.downcase
        email = identity.include?("@") ? identity : "#{identity}@nyu.edu"
        user = User.active.find_by(email: email)

        unless user&.authenticate(password.to_s)
          AuditLog.record!("auth.login_failed", user: user, changes: user ? {} : { "email" => identity })
          return [ :invalid, user ]
        end

        if user.campus_approval_pending?
          AuditLog.record!("auth.login_pending", user: user)
          return [ :pending, user ]
        end

        AuditLog.record!("auth.login", user: user)
        user.claim_welcome_credits!
        [ :ok, user ]
      end

      private

      # API authentication is independent of the HTML site's Rails session.
      def current_user
        return @api_current_user if defined?(@api_current_user)

        token = request.authorization.to_s.match(/\ABearer ([^\s]+)\z/i)&.captures&.first
        @api_current_user = token ? ApiAccessToken.user(token) : nil
      rescue ApiAccessToken::InvalidToken
        @api_current_user = nil
      end

      def require_api_sign_in
        if current_user
          if current_user.campus_approval_pending?
            render_api_error("Campus approval pending", status: :forbidden, code: "campus_pending")
          end
          return
        end

        render_api_error("Sign in required", status: :unauthorized, code: "unauthorized")
      end

      def render_parameter_missing(exception)
        render_api_error(
          "Missing required parameter: #{exception.param}",
          status: :bad_request,
          code: "invalid_request"
        )
      end

      def render_record_invalid(exception)
        render_api_error(
          "The request could not be saved",
          status: :unprocessable_entity,
          code: "validation_failed",
          details: exception.record.errors.full_messages
        )
      end

      def render_record_not_found(_exception)
        render_api_error("Resource not found", status: :not_found, code: "not_found")
      end

      def user_payload(user)
        {
          id: user.id,
          name: user.display_name,
          email: user.email,
          tier: user.tier,
          plan_name: user.plan_name,
          payment_id: "NXXXXXX#{user.id}"
        }
      end

      def wallet_payload(user)
        wallet = user.wallet!
        {
          balance: wallet.balance,
          daily_limit: wallet.daily_transfer_limit,
          remaining_daily_allowance: wallet.remaining_daily_allowance
        }
      end

      def ledger_entry_payload(entry)
        {
          id: entry.id,
          title: entry.description,
          amount: entry.amount,
          entry_type: entry.entry_type,
          created_at: entry.created_at.iso8601
        }
      end
    end
  end
end
