module EventsHelper
  # When check-in opens, in the event's campus time, e.g. "on Dec 7 at 5:45 PM".
  def checkin_opens_text(event)
    opens_at = event.checkin_opens_at.in_time_zone(event.tenant&.time_zone.presence || Time.zone)
    "on #{opens_at.strftime('%b %-d at %-l:%M %p')}"
  end

  # The URL a student opens (by scanning the QR code) to claim their check-in credits.
  def event_checkin_link(event)
    checkin_url(event.checkin_token)
  end

  # The event's check-in link drawn as a QR code image.
  def event_qr_code_tag(event)
    size = EventQrCode::IMAGE_SIZE
    image_tag EventQrCode.new(event_checkin_link(event)).data_url,
              class: "qr-code", alt: "QR code for #{event.title}", size: "#{size}x#{size}"
  end
end
