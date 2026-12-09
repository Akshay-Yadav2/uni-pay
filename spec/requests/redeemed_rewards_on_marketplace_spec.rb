require "rails_helper"

# A reward can be redeemed once per student. After that its card says so and keeps the QR
# code to collect it, and the popup says what was paid and where to find it again.
RSpec.describe "Redeemed rewards on the marketplace", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:student) do
    User.create!(name: "Ana Lopez", email: "al1234@nyu.edu", password: "password123", tier: "free", tenant: tenant)
  end
  let!(:hoodie) { MarketplaceItem.create!(tenant: tenant, name: "NYU Hoodie", credit_cost: 60, required_tier: "free") }
  let!(:mug) { MarketplaceItem.create!(tenant: tenant, name: "NYU Mug", credit_cost: 10, required_tier: "free") }

  before do
    student.create_wallet!(balance: 100)
    post login_path, params: { email: student.email, password: "password123" }
  end

  def card_for(name)
    Nokogiri::HTML(response.body).css("li.item-card").find { |card| card.at_css("h3").text == name }
  end

  it "marks a redeemed reward and keeps its QR code instead of offering it again" do
    redemption = MarketplaceRedemption.redeem!(user: student, marketplace_item: hoodie)

    get marketplace_items_path

    card = card_for("NYU Hoodie")
    expect(card.at_css(".item-redeemed").text.strip).to eq("Redeemed")
    expect(card.text).not_to include("Redeem reward")
    expect(card.at_css("details.reward-qr summary").text.strip).to eq("View QR")
    expect(card.at_css("img.reward-qr-image")["src"]).to eq(reward_pass_qr_path(token: redemption.pass_token))
    expect(card_for("NYU Mug").text).to include("Redeem reward")
  end

  it "says in the popup what was paid, the new balance and where to find it again" do
    post marketplace_item_redemption_path(hoodie)
    follow_redirect!

    popup = Nokogiri::HTML(response.body).at_css("dialog.reward-popup[open]")
    expect(popup.text.squish).to include("You have redeemed NYU Hoodie", "Your balance is now 40 credits")
    expect(popup.at_css(%(a[href="#{receipts_path}"])).text).to include("Receipts")
  end
end
