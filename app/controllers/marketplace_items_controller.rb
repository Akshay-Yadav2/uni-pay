
class MarketplaceItemsController < ApplicationController
  before_action -> { require_sign_in("Please sign in to browse the marketplace.") }
  before_action :require_catalog_manager, only: [ :new, :create ]

  def index
    # Pictures are sent by their own route, so the list skips loading their bytes.
    @items = MarketplaceItem
      .select(MarketplaceItem.column_names - [ "image_data" ])
      .where(tenant: current_user.tenant, listed: true)
      .order(:name)

    @wallet = current_user.wallet
    @redeemed = just_redeemed
    # Rewards this student already redeemed (once each): their cards show the QR instead.
    @redemptions = current_user.marketplace_redemptions.includes(:marketplace_item).index_by(&:marketplace_item_id)

    if params[:tier].present? && User::TIERS.include?(params[:tier])
      @items = @items.where(required_tier: [ nil, params[:tier] ])
    end
  end

  def new
    @item = MarketplaceItem.new
  end

  def create
    @item = MarketplaceItem.new(marketplace_item_params)
    @item.tenant = current_user.tenant
    @item.required_tier = nil if @item.required_tier.blank?

    if @item.save
      redirect_to marketplace_items_path,
                  notice: "Marketplace item was successfully created."
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  # The reward redeemed on the previous request, for the confirmation popup.
  def just_redeemed
    redemption = MarketplaceRedemption.includes(:marketplace_item).find_by_pass_token(flash[:redeemed_reward])
    redemption if redemption&.user_id == current_user.id
  end

  # Admins and campus merchants list rewards; students only browse.
  def require_catalog_manager
    return if current_user.admin? || current_user.merchant_staff?

    AuditLog.create!(
      user: current_user,
      event: "authorization.denied",
      record_type: controller_name.classify,
      ip_address: request.remote_ip
    )

    redirect_to root_path, alert: AdminOnly::NOT_AUTHORIZED
  end

  def marketplace_item_params
    params.require(:marketplace_item).permit(:name, :credit_cost, :required_tier, :image)
  end
end
