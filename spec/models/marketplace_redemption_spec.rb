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

  describe ".redeem!" do
    it "redeems an available item and deducts its cost exactly once" do
      wallet
      marketplace_item

      expect {
        MarketplaceRedemption.redeem!(user: user, marketplace_item: marketplace_item)
      }.to change { wallet.reload.balance }.from(500).to(400)

      expect(MarketplaceRedemption.count).to eq(1)

      entry = wallet.ledger_entries.last
      expect(entry.amount).to eq(-100)
      expect(entry.entry_type).to eq("redemption")
    end

    it "rejects a second redemption of the same item without deducting credits again" do
      wallet
      marketplace_item

      MarketplaceRedemption.redeem!(
        user: user,
        marketplace_item: marketplace_item
      )

      expect {
        MarketplaceRedemption.redeem!(
          user: user,
          marketplace_item: marketplace_item
        )
      }.to raise_error(MarketplaceRedemption::AlreadyRedeemed)

      expect(wallet.reload.balance).to eq(400)
      expect(MarketplaceRedemption.count).to eq(1)
      expect(wallet.ledger_entries.count).to eq(1)
    end

    it "rejects redemption when the user has insufficient credits" do
      wallet.update!(balance: 50)
      marketplace_item

      expect {
        MarketplaceRedemption.redeem!(
          user: user,
          marketplace_item: marketplace_item
        )
      }.to raise_error(MarketplaceRedemption::InsufficientCredits)

      expect(wallet.reload.balance).to eq(50)
      expect(MarketplaceRedemption.count).to eq(0)
      expect(wallet.ledger_entries.count).to eq(0)
    end

    it "rejects an unavailable reward without deducting credits" do
      wallet
      marketplace_item.update!(listed: false)

      expect {
        MarketplaceRedemption.redeem!(
          user: user,
          marketplace_item: marketplace_item
        )
      }.to raise_error(MarketplaceRedemption::UnavailableReward)

      expect(wallet.reload.balance).to eq(500)
      expect(MarketplaceRedemption.count).to eq(0)
      expect(wallet.ledger_entries.count).to eq(0)
    end
  end
end
