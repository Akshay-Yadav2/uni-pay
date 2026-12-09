class MarketplaceRedemptionsController < ApplicationController
  before_action -> {
    require_sign_in("Please sign in to redeem marketplace rewards.")
  }

  before_action :require_credit_holder
  before_action :load_marketplace_item

  def create
    redemption = MarketplaceRedemption.redeem!(
      user: current_user,
      marketplace_item: @marketplace_item
    )

    # The catalog confirms it in a popup with the reward's QR code.
    flash[:redeemed_reward] = redemption.pass_token
    redirect_to marketplace_items_path
  rescue MarketplaceRedemption::InsufficientCredits
    redirect_to marketplace_items_path,
      alert: "You do not have enough credits to redeem this reward."
  rescue MarketplaceRedemption::UnavailableReward
    redirect_to marketplace_items_path,
      alert: "Sorry, this reward is currently unavailable."
  rescue MarketplaceRedemption::IneligibleReward
    redirect_to marketplace_items_path,
      alert: "Your membership tier is not eligible for this reward."
  rescue MarketplaceRedemption::AlreadyRedeemed
    redirect_to marketplace_items_path,
      alert: "You have already redeemed this reward."
  end

  private

  def load_marketplace_item
    @marketplace_item = MarketplaceItem.find(params[:marketplace_item_id])
  end
end
