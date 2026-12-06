require "rails_helper"

# The PayDrop page shares the phone's location through app/assets/javascripts/paydrop.js.
# features/paydrop_location_sharing.feature runs that script in a real browser; these
# check the page gives it what it needs.
RSpec.describe "PayDrop location sharing", type: :request do
  let(:student) { User.create!(name: "Maya Rao", email: "mr1234@nyu.edu", password: "password123") }

  before do
    student.create_wallet!(balance: 50)
    post login_path, params: { email: student.email, password: "password123" }
    get paydrop_path
  end

  let(:page) { response.parsed_body }

  it "loads the location sharing script on the PayDrop page" do
    expect(page.at_css('script[src*="paydrop"]')).to be_present
  end

  it "tells the script where to send the location and where to refresh from" do
    card = page.at_css("[data-paydrop]")
    expect(card["data-location-url"]).to eq("/paydrop/location")
    expect(card["data-refresh-url"]).to eq("/paydrop")
  end

  it "explains that both students need PayDrop open with location allowed" do
    expect(page.at_css("[data-paydrop-status]").text).to include("location allowed")
  end

  it "always has a slot for an incoming PayDrop code, so it can appear without a reload" do
    expect(page.at_css("#paydrop-incoming-slot")).to be_present
  end

  it "shares location for students who are not VIP too, since they receive PayDrops" do
    expect(student).not_to be_vip
    expect(page.at_css("[data-paydrop]")).to be_present
  end
end
