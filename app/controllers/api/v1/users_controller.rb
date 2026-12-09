module Api
  module V1
    class UsersController < BaseController
      # PATCH /api/v1/users/:id with { user: { tier: "vip" } }
      def update
        user = User.find(params[:id])
        unless user == current_user
          return render_api_error("You can only change your own tier", status: :forbidden, code: "forbidden")
        end
        unless params.require(:user)[:tier] == "vip"
          return render_api_error("Only upgrading to VIP is supported", status: :unprocessable_entity,
                                  code: "validation_failed")
        end
        unless current_user.vip_eligible?
          return render_api_error(User::VIP_STUDENTS_ONLY_MESSAGE, status: :forbidden, code: "forbidden")
        end
        if current_user.vip?
          return render_api_error("You are already NYU Violet VIP", status: :unprocessable_entity, code: "already_vip")
        end

        if current_user.upgrade_to_vip(ip_address: request.remote_ip)
          render json: { user: user_payload(current_user.reload), wallet: wallet_payload(current_user) }
        else
          render_api_error("You need #{User::VIP_UPGRADE_COST} credits to upgrade to VIP",
                           status: :unprocessable_entity, code: "insufficient_credits")
        end
      end
    end
  end
end
