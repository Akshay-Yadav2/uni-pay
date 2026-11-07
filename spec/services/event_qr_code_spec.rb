require "rails_helper"

RSpec.describe "Event QR code" do
  let(:link) { "http://www.example.com/checkin/abc123" }

  def data_url_for(url)
    EventQrCode.new(url).data_url
  end

  def decode_png(data_url)
    ChunkyPNG::Image.from_blob(Base64.strict_decode64(data_url.delete_prefix("data:image/png;base64,")))
  end

  it "renders the link as a PNG image data URL" do
    expect(data_url_for(link)).to start_with("data:image/png;base64,")
  end

  it "produces a real, non-empty image" do
    image = decode_png(data_url_for(link))

    expect(image.width).to be > 100
    expect(image.height).to eq(image.width)
  end

  it "draws the same image for the same link" do
    expect(data_url_for(link)).to eq(data_url_for(link))
  end

  it "draws a different image for a different link" do
    expect(data_url_for(link)).not_to eq(data_url_for("http://www.example.com/checkin/zzz999"))
  end
end
