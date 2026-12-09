# The reward pass that the QR code in a redemption email opens. Staff handing out
# the reward scan it, so it needs no sign-in; the signed code in the link is what
# proves the redemption is real.
class RewardPassesController < ApplicationController
  QR_SIZE = 240

  before_action :load_redemption

  def show
  end

  def qr
    png = RQRCode::QRCode.new(reward_pass_url(token: params[:token])).as_png(size: QR_SIZE, border_modules: 2)
    send_data png.to_s, type: "image/png", disposition: "inline"
  end

  private

  # Gmail shows the QR in the redemption email by fetching it through its image proxy.
  def email_image_request?
    action_name == "qr"
  end

  def load_redemption
    @redemption = MarketplaceRedemption.includes(:user, :marketplace_item).find_by_pass_token(params[:token])
    return if @redemption

    if action_name == "qr"
      head :not_found
    else
      render :invalid, status: :not_found
    end
  end
end
