module Api
  module V1
    class CheckinsController < BaseController
      before_action :find_event

      # GET /api/v1/checkins/:token
      def show
        render json: {
          event: {
            title: @event.title,
            credit_amount: @event.credit_amount,
            campus: @event.tenant&.name,
            checkin_closes_at: @event.checkin_closes_at.iso8601
          },
          status: checkin_status
        }
      end

      # POST /api/v1/checkins/:token
      def create
        case @event.check_in!(current_user)
        when :checked_in
          render json: {
            checkin: {
              event_title: @event.title,
              credits_earned: @event.credit_amount,
              balance: current_user.wallet.reload.balance
            }
          }, status: :created
        when :already_checked_in
          render_api_error("You already checked in to #{@event.title}.", status: :conflict, code: "already_checked_in")
        when :not_started
          render_api_error("Check-in for #{@event.title} has not started yet.", status: :unprocessable_content,
                                                                                 code: "checkin_not_started")
        when :closed
          render_api_error("Check-in for #{@event.title} is closed.", status: :unprocessable_content, code: "checkin_closed")
        when :other_tenant
          render_api_error("This event is only open to #{@event.tenant.name} students.",
                           status: :forbidden, code: "other_campus")
        end
      end

      private

      # The API calls the tenant a campus.
      def checkin_status
        status = @event.checkin_status_for(current_user)
        status == :other_tenant ? "other_campus" : status.to_s
      end

      def find_event
        @event = Event.find_by(checkin_token: params[:token])
        return if @event

        render_api_error("This QR code is not valid.", status: :not_found, code: "invalid_qr_code")
      end
    end
  end
end
