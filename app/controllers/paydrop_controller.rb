class PaydropController < ApplicationController
  before_action { require_sign_in("Please sign in to use PayDrop.") }

  def show
    @incoming = PaydropRequest.incoming_for(current_user)
    @received = PaydropRequest.recently_received_by(current_user)
    @nearby = PaydropPresence.nearby_for(current_user) if current_user.vip?
    @paydrop_request = PaydropRequest.new
  end

  # The browser reports where the phone is; the nearby list is built from these.
  def update_location
    presence = current_user.paydrop_presence || current_user.build_paydrop_presence
    presence.assign_attributes(latitude: params[:latitude], longitude: params[:longitude], last_seen_at: Time.current)

    if presence.save
      head :no_content
    else
      render json: { errors: presence.errors.full_messages }, status: :unprocessable_entity
    end
  end
end
