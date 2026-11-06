require "rails_helper"

RSpec.describe Transaction, "scopes", type: :model do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:merchant) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }
  let(:student) { User.create!(email: "maya@nyu.edu", password: "password123", tenant: tenant) }

  def transaction_with(status)
    Transaction.create!(user: student, merchant: merchant, kind: "redemption", amount: 10, status: status)
  end

  describe ".completed" do
    it "returns only completed transactions" do
      done = transaction_with("completed")
      transaction_with("pending")
      transaction_with("failed")

      expect(Transaction.completed).to contain_exactly(done)
    end
  end
end
