module EventsHelper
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
