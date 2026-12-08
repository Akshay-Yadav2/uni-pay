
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

  describe "image_url" do
    def item_with_image(url)
      MarketplaceItem.new(tenant: tenant, name: "NYU Hoodie", credit_cost: 100, image_url: url)
    end

    it "is optional" do
      expect(item_with_image(nil)).to be_valid
    end

    it "accepts an http or https link" do
      expect(item_with_image("https://example.com/hoodie.jpg")).to be_valid
      expect(item_with_image("http://example.com/hoodie.png")).to be_valid
    end

    it "rejects text that is not a web link" do
      item = item_with_image("hoodie picture")

      expect(item).not_to be_valid
      expect(item.errors[:image_url]).to include("must be a link starting with http:// or https://")
    end

    it "rejects javascript links" do
      expect(item_with_image("javascript:alert(1)")).not_to be_valid
    end

    it "saves a blank link as no image" do
      item = item_with_image("   ")

      expect(item).to be_valid
      expect(item.image_url).to be_nil
    end
  end

  describe "associations" do
    it "belongs to a tenant" do
      association = described_class.reflect_on_association(:tenant)

      expect(association.macro).to eq(:belongs_to)
    end
  end

  describe "#available_to?" do
    let(:free_user) do
      User.create!(
        email: "free@nyu.edu",
        password: "password123",
        tier: "free",
        tenant: tenant
      )
    end

    let(:vip_user) do
      User.create!(
        email: "vip@nyu.edu",
        password: "password123",
        tier: "vip",
        tenant: tenant
      )
    end

    it "allows free members to access free items" do
      item = MarketplaceItem.new(
        tenant: tenant,
        name: "Notebook",
        credit_cost: 25,
        required_tier: "free"
      )

      expect(item.available_to?(free_user)).to be true
    end

    it "restricts VIP items from free members" do
      item = MarketplaceItem.new(
        tenant: tenant,
        name: "VIP Hoodie",
        credit_cost: 200,
        required_tier: "vip"
      )

      expect(item.available_to?(free_user)).to be false
    end

    it "allows VIP members to access free and VIP items" do
      free_item = MarketplaceItem.new(
        tenant: tenant,
        name: "Notebook",
        credit_cost: 25,
        required_tier: "free"
      )

      vip_item = MarketplaceItem.new(
        tenant: tenant,
        name: "VIP Hoodie",
        credit_cost: 200,
        required_tier: "vip"
      )

      expect(free_item.available_to?(vip_user)).to be true
      expect(vip_item.available_to?(vip_user)).to be true
    end
  end
end
