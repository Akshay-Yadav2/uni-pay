require "rails_helper"

RSpec.describe Merchant, type: :model do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }

  it "needs a name" do
    expect(Merchant.new(tenant: tenant)).not_to be_valid
  end

  it "is valid with a tenant and a name" do
    expect(Merchant.new(tenant: tenant, name: "Tandon Cafe")).to be_valid
  end

  it "does not allow two merchants with the same name in one tenant" do
    Merchant.create!(tenant: tenant, name: "Tandon Cafe")

    expect(Merchant.new(tenant: tenant, name: "Tandon Cafe")).not_to be_valid
  end
end
