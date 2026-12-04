# API counterpart of OrganizerOnly: only event organizers (and admins) may use these
# endpoints. Signing in is already checked by Api::V1::BaseController (401), so this
# guard only has to answer 403 for everyone else.
module Api
  module V1
    module EventOrganizerOnly
      extend ActiveSupport::Concern

      included do
        before_action :require_event_organizer
      end

      private

      def require_event_organizer
        return if current_user.event_organizer?

        render_api_error("You are not authorized to access this resource", status: :forbidden, code: "forbidden")
      end
    end
  end
end
