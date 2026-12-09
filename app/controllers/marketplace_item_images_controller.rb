# Serves a listing's uploaded picture. Only members of the item's campus can see it.
class MarketplaceItemImagesController < ApplicationController
  before_action -> { require_sign_in("Please sign in to browse the marketplace.") }

  def show
    item = MarketplaceItem.find_by(id: params[:marketplace_item_id], tenant: current_user.tenant)
    return head :not_found unless item&.image?

    expires_in 1.hour
    send_data item.image_data, type: item.image_content_type, disposition: "inline"
  end
end
