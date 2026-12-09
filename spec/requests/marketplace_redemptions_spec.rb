require "rails_helper"

RSpec.describe "Marketplace reward redemptions", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }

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
    post login_path, params: {
      email: user.email,
      password: "password123"
    }
  end

  describe "POST /marketplace_items/:marketplace_item_id/redemption" do
    it "requires the user to sign in" do
      post marketplace_item_redemption_path(marketplace_item)

      expect(response).to redirect_to(login_path)
      expect(wallet.reload.balance).to eq(500)
    end

    context "when signed in" do
      before do
        wallet
        sign_in(user)
      end

      it "redeems an available reward and deducts credits" do
        post marketplace_item_redemption_path(marketplace_item)

        expect(response).to redirect_to(marketplace_items_path)
        follow_redirect!
        expect(response.body).to include("You have redeemed NYU Hoodie")
        expect(wallet.reload.balance).to eq(400)
        expect(MarketplaceRedemption.count).to eq(1)
      end

      it "rejects redemption when the balance is insufficient" do
        wallet.update!(balance: 50)

        post marketplace_item_redemption_path(marketplace_item)

        expect(response).to redirect_to(marketplace_items_path)
        expect(flash[:alert]).to include("not have enough credits")
        expect(wallet.reload.balance).to eq(50)
        expect(MarketplaceRedemption.count).to eq(0)
      end

      it "rejects redemption when the reward is unavailable" do
        marketplace_item.update!(listed: false)

        post marketplace_item_redemption_path(marketplace_item)

        expect(response).to redirect_to(marketplace_items_path)
        expect(flash[:alert]).to include("currently unavailable")
        expect(wallet.reload.balance).to eq(500)
        expect(MarketplaceRedemption.count).to eq(0)
      end

      it "rejects a duplicate redemption without deducting credits again" do
        post marketplace_item_redemption_path(marketplace_item)

        expect(wallet.reload.balance).to eq(400)
        expect(MarketplaceRedemption.count).to eq(1)

        post marketplace_item_redemption_path(marketplace_item)

        expect(response).to redirect_to(marketplace_items_path)
        expect(flash[:alert]).to include("already redeemed this reward")
        expect(wallet.reload.balance).to eq(400)
        expect(MarketplaceRedemption.count).to eq(1)
      end
    end
  end
end
