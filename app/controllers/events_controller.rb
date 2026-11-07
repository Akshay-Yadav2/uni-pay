class EventsController < ApplicationController
  before_action -> { require_sign_in("Please sign in to manage events.") }
  before_action :require_event_organizer

  # GET /events/new
  def new
    @event = Event.new
  end

  # POST /events
  def create
    @event = Event.new(event_params.merge(tenant: current_user.tenant))
    @event.save(context: :organizer)

    redirect_to event_path(@event), notice: "Event created."
  end

  # GET /events/:id
  def show
    @event = Event.where(tenant: current_user.tenant).find(params[:id])
  end

  private

  def event_params
    params.require(:event).permit(:title, :description, :event_date, :credit_amount)
  end

  def require_event_organizer
    return if current_user.event_organizer?

    redirect_to root_path, alert: "You are not authorized to access this page"
  end
end
