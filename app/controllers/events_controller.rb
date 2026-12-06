class EventsController < ApplicationController
  include OrganizerOnly

  # GET /events
  def index
    @events = Event.where(tenant: current_user.tenant).order(event_date: :desc)
  end

  # GET /events/new
  def new
    @event = Event.new
  end

  # POST /events
  def create
    @event = Event.new(event_params.merge(tenant: current_user.tenant))

    if @event.save(context: :organizer)
      redirect_to event_path(@event), notice: "Event created."
    else
      render :new, status: :unprocessable_content
    end
  end

  # GET /events/:id
  def show
    @event = Event.where(tenant: current_user.tenant).find(params[:id])
  end

  private

  def event_params
    params.require(:event).permit(:title, :description, :event_date, :credit_amount)
  end
end
