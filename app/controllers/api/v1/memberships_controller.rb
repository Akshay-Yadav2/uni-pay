module Api
  module V1
    class MembershipsController < BaseController
      VIP_PLAN_NAME = "NYU Violet VIP".freeze

      # GET /api/v1/membership
      def show
        membership = {
          tier: current_user.tier,
          plan_name: current_user.plan_name,
          daily_transfer_limit: Wallet::DAILY_TRANSFER_LIMITS.fetch(current_user.tier),
          vip_offer: current_user.vip? ? nil : vip_offer
        }

        render json: { membership: membership }
      end

      private

      def vip_offer
        {
          plan_name: VIP_PLAN_NAME,
          cost: User::VIP_UPGRADE_COST,
          daily_transfer_limit: Wallet::DAILY_TRANSFER_LIMITS.fetch("vip"),
          affordable: current_user.wallet!.balance >= User::VIP_UPGRADE_COST
        }
      end
    end
  end
end
