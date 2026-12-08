# Lets students see the events coming up on their campus. Credits are still only paid by
# scanning the QR code at the event, so this page never shows the code or the check-in link.
class UpcomingEventsController < ApplicationController
  before_action -> { require_sign_in("Please sign in to see upcoming events.") }

  # GET /upcoming-events
  def index
    @events = Event.where(tenant_id: [ current_user.tenant_id, nil ])
                   .where("checkin_closes_at > ?", Time.current)
                   .where.not(event_date: nil)
                   .includes(:tenant)
                   .order(:event_date)
  end
end
