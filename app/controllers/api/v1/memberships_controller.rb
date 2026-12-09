module Api
  module V1
    class MembershipsController < BaseController
      VIP_PLAN_NAME = "NYU Violet VIP".freeze

      # GET /api/v1/membership
      def show
        membership = {
          tier: current_user.tier,
          plan_name: current_user.plan_name,
          daily_transfer_limit: SystemParameter.daily_limit_for(current_user.tier),
          vip_offer: current_user.can_go_vip? ? vip_offer : nil
        }

        render json: { membership: membership }
      end

      private

      def vip_offer
        {
          plan_name: VIP_PLAN_NAME,
          cost: User::VIP_UPGRADE_COST,
          daily_transfer_limit: SystemParameter.daily_limit_for("vip"),
          affordable: current_user.wallet!.balance >= User::VIP_UPGRADE_COST
        }
      end
    end
  end
end
