module Api
  module V1
    class MarketplaceRedemptionsController < BaseController
      def create
        item = MarketplaceItem.find_by!(
          id: params[:marketplace_item_id],
          tenant: current_user.tenant
        )

        redemption = MarketplaceRedemption.redeem!(
          user: current_user,
          marketplace_item: item
        )

        render json: {
          redemption: {
            id: redemption.id,
            marketplace_item_id: item.id,
            name: item.name,
            credits_spent: redemption.credits_spent,
            remaining_balance: current_user.wallet.reload.balance
          }
        }, status: :created

      rescue MarketplaceRedemption::InsufficientCredits
        render_api_error(
          "You do not have enough credits to redeem this reward.",
          status: :unprocessable_content,
          code: "insufficient_credits"
        )

      rescue MarketplaceRedemption::UnavailableReward
        render_api_error(
          "Sorry, this reward is currently unavailable.",
          status: :unprocessable_content,
          code: "unavailable_reward"
        )

      rescue MarketplaceRedemption::IneligibleReward
        render_api_error(
          "Your membership tier is not eligible for this reward.",
          status: :forbidden,
          code: "ineligible_reward"
        )

      rescue MarketplaceRedemption::AlreadyRedeemed
        render_api_error(
          "You have already redeemed this reward.",
          status: :conflict,
          code: "already_redeemed"
        )
      end
    end
  end
end
