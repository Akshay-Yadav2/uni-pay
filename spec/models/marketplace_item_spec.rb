require "rails_helper"

RSpec.describe MarketplaceItem, type: :model do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }

  describe "validations" do
    it "is valid with a name, positive credit cost, and tenant" do
      item = MarketplaceItem.new(
        tenant: tenant,
        name: "NYU Hoodie",
        credit_cost: 100,
        required_tier: "free",
        listed: true
      )

      expect(item).to be_valid
    end

    it "requires a name" do
      item = MarketplaceItem.new(
        tenant: tenant,
        credit_cost: 100
      )

      expect(item).not_to be_valid
      expect(item.errors[:name]).to be_present
    end

    it "requires a positive integer credit cost" do
      item = MarketplaceItem.new(
        tenant: tenant,
        name: "NYU Hoodie",
        credit_cost: 0
      )

      expect(item).not_to be_valid
      expect(item.errors[:credit_cost]).to be_present
    end

    it "rejects an unsupported membership tier" do
      item = MarketplaceItem.new(
        tenant: tenant,
        name: "NYU Hoodie",
        credit_cost: 100,
        required_tier: "gold"
      )

      expect(item).not_to be_valid
      expect(item.errors[:required_tier]).to be_present
    end

    it "allows an item without a tier requirement" do
      item = MarketplaceItem.new(
        tenant: tenant,
        name: "Campus Notebook",
        credit_cost: 25,
        required_tier: nil
      )

      expect(item).to be_valid
    end
  end

  describe "associations" do
    it "belongs to a tenant" do
      association = described_class.reflect_on_association(:tenant)

      expect(association.macro).to eq(:belongs_to)
    end
  end
end