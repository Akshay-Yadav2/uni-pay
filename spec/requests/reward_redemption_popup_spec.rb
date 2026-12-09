require "rails_helper"

# Redeeming a reward confirms it in a popup on the marketplace page, with a
# "View QR" button that shows the QR code of the reward pass.
RSpec.describe "Reward redemption popup", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:student) do
    User.create!(name: "Ana Lopez", email: "al1234@nyu.edu", password: "password123", tier: "free", tenant: tenant)
  end
  let(:item) { MarketplaceItem.create!(tenant: tenant, name: "NYU Hoodie", credit_cost: 60, required_tier: "free") }

  before do
    student.create_wallet!(balance: 100)
    post login_path, params: { email: student.email, password: "password123" }
  end

  def popup
    Nokogiri::HTML(response.body).at_css("dialog.reward-popup[open]")
  end

  def redeem
    post marketplace_item_redemption_path(item)
    follow_redirect!
  end

  it "confirms the redemption in a popup" do
    redeem

    expect(popup).to be_present
    expect(popup.text.squish).to include("You have redeemed NYU Hoodie", "60 credits")
  end

  it "has a View QR button that holds the QR code of the reward pass" do
    redeem

    pass_token = MarketplaceRedemption.sole.pass_token
    qr = popup.at_css("details.reward-qr")
    expect(qr.at_css("summary").text.strip).to eq("View QR")
    expect(qr.at_css("img")["src"]).to eq(reward_pass_qr_path(token: pass_token))
  end

  it "shows the popup only once, right after redeeming" do
    redeem
    get marketplace_items_path

    expect(popup).to be_nil
  end

  it "shows no popup when the redemption fails" do
    student.wallet.update!(balance: 10)

    redeem

    expect(popup).to be_nil
    expect(response.body).to include("You do not have enough credits")
  end
end
