require "rails_helper"

RSpec.describe Transaction, type: :model do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:student) { User.create!(email: "student@nyu.edu", password: "password123", tenant: tenant) }
  let(:merchant) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }

  def build_transaction(attrs = {})
    Transaction.new({ user: student, merchant: merchant, kind: "redemption", amount: 50 }.merge(attrs))
  end

  describe "validations" do
    it "is valid with a user, a merchant, a kind and an amount" do
      expect(build_transaction).to be_valid
    end

    it "rejects an unknown kind" do
      expect(build_transaction(kind: "barter")).not_to be_valid
    end

    it "rejects a zero or negative amount" do
      expect(build_transaction(amount: 0)).not_to be_valid
      expect(build_transaction(amount: -5)).not_to be_valid
    end

    it "rejects an unknown status" do
      expect(build_transaction(status: "half-done")).not_to be_valid
    end
  end

  describe "the human readable reference" do
    it "assigns one on creation" do
      transaction = build_transaction
      transaction.save!

      expect(transaction.reference).to be_present
    end

    it "gives two transactions different references" do
      first = build_transaction.tap(&:save!)
      second = build_transaction.tap(&:save!)

      expect(first.reference).not_to eq(second.reference)
    end

    it "keeps the reference it was given rather than overwriting it" do
      transaction = build_transaction(reference: "NYU-FIXED-1").tap(&:save!)

      expect(transaction.reload.reference).to eq("NYU-FIXED-1")
    end
  end

  describe "associations" do
    it "knows the merchant it was spent at" do
      expect(build_transaction.merchant.name).to eq("Tandon Cafe")
    end
  end
end
