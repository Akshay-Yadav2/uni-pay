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
  end
end