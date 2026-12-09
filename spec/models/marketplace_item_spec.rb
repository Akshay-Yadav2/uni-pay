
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

  describe "picture upload" do
    def item_with_picture(upload)
      MarketplaceItem.new(tenant: tenant, name: "NYU Hoodie", credit_cost: 100, image: upload)
    end

    def upload(name, type)
      Rack::Test::UploadedFile.new(file_fixture(name), type)
    end

    it "is optional" do
      item = item_with_picture(nil)

      expect(item).to be_valid
      expect(item.image?).to be(false)
    end

    it "stores an uploaded picture and its type" do
      item = item_with_picture(upload("hoodie.png", "image/png"))

      expect(item).to be_valid
      expect(item.image?).to be(true)
      expect(item.image_content_type).to eq("image/png")
      expect(item.image_data).to eq(file_fixture("hoodie.png").binread)
    end

    it "rejects a file that is not a picture, even when it claims to be one" do
      item = item_with_picture(upload("not_a_picture.txt", "image/png"))

      expect(item).not_to be_valid
      expect(item.errors[:image]).to include("must be a PNG, JPG, GIF or WebP picture")
      expect(item.image?).to be(false)
    end

    it "rejects a picture over 2 MB" do
      big = file_fixture("hoodie.png").binread + ("0" * 2.megabytes)
      big_upload = Rack::Test::UploadedFile.new(StringIO.new(big), "image/png", original_filename: "big.png")

      item = item_with_picture(big_upload)

      expect(item).not_to be_valid
      expect(item.errors[:image]).to include("must be smaller than 2 MB")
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
