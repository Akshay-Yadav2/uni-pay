
require "rails_helper"

RSpec.describe MarketplaceRedemption, type: :model do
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

  describe ".create!" do
    it "redeems an available item and deducts its cost exactly once" do
      wallet
      marketplace_item

      expect {
        MarketplaceRedemption.create!(user: user, marketplace_item: marketplace_item)
      }.to change { wallet.reload.balance }.from(500).to(400)

      expect(MarketplaceRedemption.count).to eq(1)

      entry = wallet.ledger_entries.last
      expect(entry.amount).to eq(-100)
      expect(entry.entry_type).to eq("redemption")
    end
  end
end
