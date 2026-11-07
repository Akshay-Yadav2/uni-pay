# Draws a link (such as an event's check-in URL) as a QR code PNG and returns it as
# a data URL, so the page can show the image without storing a file.
class EventQrCode
  IMAGE_SIZE = 240

  def initialize(url)
    @url = url
  end

  def data_url
    RQRCode::QRCode.new(@url).as_png(size: IMAGE_SIZE, border_modules: 2).to_data_url
  end
end
