require "rails_helper"

# When the sender types in the code, the recipient's PayDrop page should say the payment
# arrived and then take them home. paydrop.js only shows this for a PayDrop the page was
# already showing a code for, so the page marks both.
RSpec.describe "PayDrop payment received", type: :request do
  let(:akshay) { User.create!(name: "Akshay Yadav", email: "ay3417@nyu.edu", password: "password123", tier: "vip") }
  let(:maya) { User.create!(name: "Maya Rao", email: "mr1234@nyu.edu", password: "password123") }

  before do
    akshay.create_wallet!(balance: 200)
    maya.create_wallet!(balance: 50)
  end

  def sign_in_as(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  def received_panel
    response.parsed_body.at_css("#paydrop-received-slot .paydrop-received")
  end

  it "tags the code panel with the PayDrop it belongs to" do
    paydrop = PaydropRequest.create!(sender: akshay, recipient: maya, amount: 25)
    sign_in_as(maya)

    get paydrop_path

    expect(response.parsed_body.at_css(".paydrop-incoming")["data-paydrop-request-id"]).to eq(paydrop.id.to_s)
  end

  it "has a hidden Payment received screen, with a way home, once the sender confirms the code" do
    paydrop = PaydropRequest.create!(sender: akshay, recipient: maya, amount: 25)
    paydrop.confirm!(paydrop.code)
    sign_in_as(maya)

    get paydrop_path

    expect(received_panel["data-paydrop-received-id"]).to eq(paydrop.id.to_s)
    expect(received_panel["hidden"]).not_to be_nil
    expect(received_panel.text.squish).to include("Payment received", "You received 25 credits from Akshay Yadav")
    expect(received_panel.css("a").map { |a| a["href"] }).to include(dashboard_path)
    expect(response.parsed_body.at_css("[data-paydrop]")["data-home-url"]).to eq(dashboard_path)
  end

  it "does not offer it for an old PayDrop or to the sender" do
    paydrop = PaydropRequest.create!(sender: akshay, recipient: maya, amount: 25)
    paydrop.confirm!(paydrop.code)

    sign_in_as(akshay)
    get paydrop_path
    expect(received_panel).to be_nil

    travel 3.minutes do
      sign_in_as(maya)
      get paydrop_path
      expect(received_panel).to be_nil
    end
  end
end
