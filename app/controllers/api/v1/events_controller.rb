module Api
  module V1
    class EventsController < BaseController
      include EventOrganizerOnly

      # POST /api/v1/events
      # Validation failures raise RecordInvalid, which BaseController turns into a 422.
      def create
        event = Event.new(event_params.merge(tenant: current_user.tenant))
        event.save!(context: :organizer)

        render json: { event: event_payload(event) }, status: :created
      end

      # GET /api/v1/events/:id
      def show
        event = Event.where(tenant: current_user.tenant).find(params[:id])

        render json: { event: event_payload(event) }
      end

      private

      def event_params
        params.permit(:title, :description, :event_date, :credit_amount)
      end

      def event_payload(event)
        checkin_url = helpers.event_checkin_link(event)

        {
          id: event.id,
          title: event.title,
          description: event.description,
          event_date: event.event_date&.iso8601,
          credit_amount: event.credit_amount,
          checkin_url: checkin_url,
          qr_code: EventQrCode.new(checkin_url).data_url
        }
      end
    end
  end
end
