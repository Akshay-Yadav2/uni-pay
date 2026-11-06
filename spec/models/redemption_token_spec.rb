require "rails_helper"

RSpec.describe RedemptionToken, type: :model do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:student) do
    User.create!(name: "Maya Student", email: "maya@nyu.edu", password: "password123", tenant: tenant)
  end

  def build_token(attrs = {})
    RedemptionToken.new({ user: student, amount: 50 }.merge(attrs))
  end

  describe "validations" do
    it "is valid with a student and a positive amount" do
      expect(build_token).to be_valid
    end

    it "requires a student" do
      expect(build_token(user: nil)).not_to be_valid
    end

    it "requires a positive whole number of credits" do
      expect(build_token(amount: 0)).not_to be_valid
      expect(build_token(amount: -5)).not_to be_valid
      expect(build_token(amount: 2.5)).not_to be_valid
      expect(build_token(amount: nil)).not_to be_valid
    end

    it "only allows the unused and redeemed statuses" do
      expect(build_token(status: "redeemed")).to be_valid
      expect(build_token(status: "bogus")).not_to be_valid
    end

    it "does not allow two tokens with the same code" do
      build_token(code: "VALID123").save!

      duplicate = build_token(code: "VALID123")
      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:code]).to include("has already been taken")
    end
  end

  describe "code" do
    it "is generated automatically and is different for every token" do
      first = build_token.tap(&:save!)
      second = build_token.tap(&:save!)

      expect(first.code).to be_present
      expect(first.code).not_to eq(second.code)
    end
  end

  describe "status" do
    it "starts out unused" do
      token = build_token

      expect(token.status).to eq("unused")
      expect(token).not_to be_redeemed
    end
  end

  describe "#redeem!" do
    let(:merchant) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }
    let!(:wallet) { Wallet.create!(user: student, balance: 200) }
    let(:token) { build_token(code: "VALID123").tap(&:save!) }

    it "marks the token as redeemed" do
      token.redeem!(merchant: merchant)

      expect(token.reload).to be_redeemed
    end

    it "records when and where the token was redeemed" do
      token.redeem!(merchant: merchant)

      expect(token.reload.merchant).to eq(merchant)
      expect(token.redeemed_at).to be_within(5.seconds).of(Time.current)
    end

    it "debits the student's wallet and returns the completed transaction" do
      transaction = token.redeem!(merchant: merchant)

      expect(wallet.reload.balance).to eq(150)
      expect(transaction).to have_attributes(user: student, merchant: merchant, amount: 50, status: "completed")
    end

    it "leaves the token unused when the student cannot cover it" do
      wallet.update!(balance: 10)

      expect { token.redeem!(merchant: merchant) }.to raise_error(Transaction::InsufficientCredits)

      expect(token.reload).not_to be_redeemed
      expect(wallet.reload.balance).to eq(10)
    end
  end
end
