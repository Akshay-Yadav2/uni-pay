
class MarketplaceItemsController < ApplicationController
  before_action -> { require_sign_in("Please sign in to browse the marketplace.") }

  def index
    @items = MarketplaceItem
      .where(tenant: current_user.tenant, listed: true)
      .order(:name)

    @wallet = current_user.wallet

    if params[:tier].present? && User::TIERS.include?(params[:tier])
      @items = @items.where(required_tier: [ nil, params[:tier] ])
    end
  end
end
