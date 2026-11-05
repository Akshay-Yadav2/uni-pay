class CheckinsController < ApplicationController
  before_action :require_sign_in
  before_action :find_event

  # GET /checkin/:token (the page a QR code opens)
  def show
    @already_checked_in = @event.event_checkins.exists?(user: current_user)
  end

  # POST /checkin/:token
  def create
    if @event.event_checkins.exists?(user: current_user)
      redirect_to checkin_path(@event.checkin_token), alert: "You already checked in to #{@event.title}."
    elsif !@event.checkin_open?
      redirect_to checkin_path(@event.checkin_token), alert: "Check-in for #{@event.title} is closed."
    else
      wallet = current_user.wallet || current_user.create_wallet!(balance: 0)
      EventCheckin.transaction do
        @event.event_checkins.create!(user: current_user)
        wallet.credit!(@event.credit_amount, description: "Event: #{@event.title} check-in")
      end
      redirect_to checkin_path(@event.checkin_token),
                  notice: "You earned #{@event.credit_amount} credits for #{@event.title}!"
    end
  end

  private

  def require_sign_in
    return if current_user.present?

    redirect_to login_path, alert: "Please sign in to claim event credits."
  end

  def find_event
    @event = Event.find_by(checkin_token: params[:token])
    render :invalid, status: :not_found if @event.nil?
  end
end
