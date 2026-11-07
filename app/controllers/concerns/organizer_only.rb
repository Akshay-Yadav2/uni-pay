# Shared guard for event-organizer pages: guests are sent to sign in and anyone
# who is not an organizer (or admin) is sent home.
module OrganizerOnly
  extend ActiveSupport::Concern

  NOT_AUTHORIZED = "You are not authorized to access this page".freeze

  included do
    before_action -> { require_sign_in("Please sign in to manage events.") }
    before_action :require_event_organizer
  end

  private

  def require_event_organizer
    return if current_user.event_organizer?

    redirect_to root_path, alert: NOT_AUTHORIZED
  end
end
