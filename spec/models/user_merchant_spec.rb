require "rails_helper"

RSpec.describe User, "merchant staff link", type: :model do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:merchant) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }

  def build_user(attrs = {})
    User.new({ email: "casey@nyu.edu", password: "password123", tenant: tenant }.merge(attrs))
  end

  it "does not need a merchant, as for students" do
    expect(build_user).to be_valid
  end

  it "can be linked to the merchant the person works for" do
    user = build_user(role: "merchant", merchant: merchant)

    expect(user).to be_valid
    expect(user.merchant).to eq(merchant)
  end

  it "lists the staff of a merchant" do
    cashier = build_user(role: "merchant", merchant: merchant).tap(&:save!)

    expect(merchant.staff).to contain_exactly(cashier)
  end

  describe "#merchant_staff?" do
    it "is true for a merchant-role user linked to a merchant" do
      expect(build_user(role: "merchant", merchant: merchant)).to be_merchant_staff
    end

    it "is false for a merchant-role user with no merchant" do
      expect(build_user(role: "merchant")).not_to be_merchant_staff
    end

    it "is false for a student, even if linked to a merchant" do
      expect(build_user(role: "student", merchant: merchant)).not_to be_merchant_staff
    end
  end
end
