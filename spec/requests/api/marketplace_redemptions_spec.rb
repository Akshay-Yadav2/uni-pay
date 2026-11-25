require "rails_helper"

RSpec.describe "Marketplace Redemption API", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:other_tenant) { Tenant.create!(name: "NYU Stern") }

  let(:user) do
    User.create!(
      email: "student@nyu.edu",
      password: "password123",
      tier: "free",
      tenant: tenant
    )
  end

  let(:wallet) { Wallet.create!(user: user, balance: 500) }

  let(:marketplace_item) do
    MarketplaceItem.create!(
      tenant: tenant,
      name: "NYU Hoodie",
      credit_cost: 100,
      required_tier: "free",
      listed: true
    )
  end

  def sign_in(user)
    post "/api/v1/session", params: {
      email: user.email,
      password: "password123"
    }, as: :json

    expect(response).to have_http_status(:ok)
    @api_token = response.parsed_body.fetch("token")
  end

  def auth_headers
    @api_token ? { "Authorization" => "Bearer #{@api_token}" } : {}
  end

  def json_body
    JSON.parse(response.body)
  end

  def redeem(item)
    post "/api/v1/marketplace_items/#{item.id}/redemption",
         as: :json, headers: auth_headers
  end

  describe "POST /api/v1/marketplace_items/:marketplace_item_id/redemption" do
    context "when not signed in" do
      it "rejects unauthenticated requests" do
        wallet

        expect {
          redeem(marketplace_item)
        }.not_to change(MarketplaceRedemption, :count)

        expect(response).to have_http_status(:unauthorized)
        expect(json_body["error"]["code"]).to eq("unauthorized")
        expect(wallet.reload.balance).to eq(500)
      end
    end

    context "when signed in" do
      before do
        wallet
        sign_in(user)
      end

      it "successfully redeems a reward and deducts credits" do
        expect {
          redeem(marketplace_item)
        }.to change(MarketplaceRedemption, :count).by(1)

        expect(response).to have_http_status(:created)
        expect(wallet.reload.balance).to eq(400)

        redemption = MarketplaceRedemption.last

        expect(redemption.user).to eq(user)
        expect(redemption.marketplace_item).to eq(marketplace_item)
        expect(redemption.credits_spent).to eq(100)

        expect(json_body["redemption"]["id"]).to eq(redemption.id)
        expect(json_body["redemption"]["marketplace_item_id"]).to eq(marketplace_item.id)
        expect(json_body["redemption"]["name"]).to eq("NYU Hoodie")
        expect(json_body["redemption"]["credits_spent"]).to eq(100)
        expect(json_body["redemption"]["remaining_balance"]).to eq(400)
      end

      it "creates a ledger entry for the redemption" do
        expect {
          redeem(marketplace_item)
        }.to change { wallet.ledger_entries.count }.by(1)

        expect(response).to have_http_status(:created)

        entry = wallet.ledger_entries.last

        expect(entry.amount).to eq(-100)
        expect(entry.entry_type).to eq("redemption")
        expect(entry.description).to eq(
          "Marketplace redemption: NYU Hoodie"
        )
      end

      it "rejects redemption when credits are insufficient" do
        wallet.update!(balance: 50)

        expect {
          redeem(marketplace_item)
        }.not_to change(MarketplaceRedemption, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(json_body["error"]["code"]).to eq("insufficient_credits")
        expect(wallet.reload.balance).to eq(50)
      end

      it "rejects redemption of an unlisted reward" do
        marketplace_item.update!(listed: false)

        expect {
          redeem(marketplace_item)
        }.not_to change(MarketplaceRedemption, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(json_body["error"]["code"]).to eq("unavailable_reward")
        expect(wallet.reload.balance).to eq(500)
      end

      it "rejects VIP rewards for free members" do
        marketplace_item.update!(required_tier: "vip")

        expect {
          redeem(marketplace_item)
        }.not_to change(MarketplaceRedemption, :count)

        expect(response).to have_http_status(:forbidden)
        expect(json_body["error"]["code"]).to eq("ineligible_reward")
        expect(wallet.reload.balance).to eq(500)
      end

      it "allows VIP members to redeem VIP rewards" do
        user.update!(tier: "vip")
        marketplace_item.update!(required_tier: "vip")

        expect {
          redeem(marketplace_item)
        }.to change(MarketplaceRedemption, :count).by(1)

        expect(response).to have_http_status(:created)
        expect(wallet.reload.balance).to eq(400)
      end

      it "rejects duplicate redemptions without deducting credits again" do
        redeem(marketplace_item)

        expect(response).to have_http_status(:created)
        expect(wallet.reload.balance).to eq(400)

        expect {
          redeem(marketplace_item)
        }.not_to change(MarketplaceRedemption, :count)

        expect(response).to have_http_status(:conflict)
        expect(json_body["error"]["code"]).to eq("already_redeemed")
        expect(wallet.reload.balance).to eq(400)
        expect(wallet.ledger_entries.where(entry_type: "redemption").count).to eq(1)
      end

      it "rejects rewards belonging to another tenant" do
        other_item = MarketplaceItem.create!(
          tenant: other_tenant,
          name: "Stern Hoodie",
          credit_cost: 100,
          required_tier: "free",
          listed: true
        )

        expect {
          redeem(other_item)
        }.not_to change(MarketplaceRedemption, :count)

        expect(response).to have_http_status(:not_found)
        expect(json_body["error"]["code"]).to eq("not_found")
        expect(wallet.reload.balance).to eq(500)
      end

      it "returns not found for a nonexistent reward" do
        post "/api/v1/marketplace_items/999999/redemption",
             as: :json, headers: auth_headers

        expect(response).to have_http_status(:not_found)
        expect(json_body["error"]["code"]).to eq("not_found")
        expect(wallet.reload.balance).to eq(500)
        expect(MarketplaceRedemption.count).to eq(0)
      end

      it "rejects redemption when the user has no wallet" do
        wallet.destroy!

        expect {
          redeem(marketplace_item)
        }.not_to change(MarketplaceRedemption, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(json_body["error"]["code"]).to eq("insufficient_credits")
      end

      it "allows redemption when the balance exactly matches the cost" do
        wallet.update!(balance: 100)

        expect {
          redeem(marketplace_item)
        }.to change(MarketplaceRedemption, :count).by(1)

        expect(response).to have_http_status(:created)
        expect(wallet.reload.balance).to eq(0)
        expect(json_body["redemption"]["remaining_balance"]).to eq(0)
      end
    end
  end
end
