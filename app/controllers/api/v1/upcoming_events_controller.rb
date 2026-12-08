module Api
  module V1
    # The API version of the student Upcoming events page. It never includes the check-in link or
    # QR code, so the credits are still only paid by scanning the code at the event.
    class UpcomingEventsController < BaseController
      # GET /api/v1/upcoming_events
      def index
        events = Event.where(tenant_id: [ current_user.tenant_id, nil ])
                      .where("checkin_closes_at > ?", Time.current)
                      .where.not(event_date: nil)
                      .order(:event_date)

        render json: { events: events.map { |event| event_payload(event) } }
      end

      private

      def event_payload(event)
        {
          id: event.id,
          title: event.title,
          description: event.description,
          event_date: event.event_date.iso8601,
          credit_amount: event.credit_amount,
          checkin_opens_at: event.checkin_opens_at.iso8601,
          checkin_open: event.checkin_started?,
          checked_in: event.checked_in?(current_user)
        }
      end
    end
  end
end
