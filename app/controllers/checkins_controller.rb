class CheckinsController < ApplicationController
  before_action -> { require_sign_in("Please sign in to claim event credits.") }
  before_action :find_event

  # GET /checkin/:token (the page a QR code opens)
  def show
    @already_checked_in = @event.checked_in?(current_user)
  end

  # POST /checkin/:token
  def create
    result = @event.check_in!(current_user)
    redirect_to checkin_path(@event.checkin_token), checkin_flash(result)
  end

  private

  def checkin_flash(result)
    case result
    when :checked_in then { notice: "You earned #{@event.credit_amount} credits for #{@event.title}!" }
    when :other_tenant then { alert: "This event is only open to #{@event.tenant&.name} students." }
    when :already_checked_in then { alert: "You already checked in to #{@event.title}." }
    when :not_started then { alert: "Check-in for #{@event.title} opens #{helpers.checkin_opens_text(@event)}." }
    else { alert: "Check-in for #{@event.title} is closed." }
    end
  end

  def find_event
    @event = Event.find_by(checkin_token: params[:token])
    render :invalid, status: :not_found if @event.nil?
  end
end
