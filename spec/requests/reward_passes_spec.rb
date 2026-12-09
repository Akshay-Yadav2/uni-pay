require "rails_helper"

# The QR code in a redemption email opens the reward pass: a page anyone can scan
# at pickup to see that the reward was really redeemed.
RSpec.describe "Reward passes", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:student) { User.create!(name: "Ana Lopez", email: "al1234@nyu.edu", password: "password123", tenant: tenant) }
  let(:item) { MarketplaceItem.create!(tenant: tenant, name: "NYU Hoodie", credit_cost: 60, required_tier: "free") }
  let(:redemption) { MarketplaceRedemption.create!(user: student, marketplace_item: item, credits_spent: 60) }

  describe "GET /rewards/pass/:token" do
    it "shows the reward, who redeemed it and for how much, without signing in" do
      get reward_pass_path(token: redemption.pass_token)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Valid reward", "NYU Hoodie", "Ana Lopez", "60 credits")
    end

    it "says a made-up or altered code is not a valid reward" do
      get reward_pass_path(token: "#{redemption.pass_token}x")

      expect(response).to have_http_status(:not_found)
      expect(response.body).to include("not a valid Uni Pay reward")
    end

    it "does not accept a redemption's plain id as a code" do
      get reward_pass_path(token: redemption.id)

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "GET /rewards/pass/:token/qr" do
    it "draws the pass link as a QR code PNG" do
      get reward_pass_qr_path(token: redemption.pass_token)

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq("image/png")
      expected = RQRCode::QRCode.new(reward_pass_url(token: redemption.pass_token, host: "www.example.com"))
                               .as_png(size: RewardPassesController::QR_SIZE, border_modules: 2).to_s
      expect(response.body.b).to eq(expected.b)
    end

    # Gmail fetches email images through its own proxy, which names itself as an
    # old Firefox. Turning it away left the QR code blank in students' inboxes.
    it "serves the QR code to Gmail's image proxy, so it shows in the email" do
      get reward_pass_qr_path(token: redemption.pass_token),
          headers: { "User-Agent" => "Mozilla/5.0 (Windows NT 5.1; rv:11.0) Gecko Firefox/11.0 (via ggpht.com GoogleImageProxy)" }

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq("image/png")
    end

    it "still asks an old browser to upgrade before showing the pass page" do
      get reward_pass_path(token: redemption.pass_token),
          headers: { "User-Agent" => "Mozilla/5.0 (Windows NT 5.1; rv:11.0) Gecko Firefox/11.0" }

      expect(response).to have_http_status(:not_acceptable)
    end

    it "draws nothing for an invalid code" do
      get reward_pass_qr_path(token: "nope")

      expect(response).to have_http_status(:not_found)
    end
  end
end
