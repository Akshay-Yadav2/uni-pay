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

  describe "#redeem! on a token that was already redeemed" do
    let(:merchant) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }
    let!(:wallet) { Wallet.create!(user: student, balance: 200) }
    let(:token) { build_token(code: "USED456", status: "redeemed", redeemed_at: 1.hour.ago).tap(&:save!) }

    it "raises AlreadyRedeemed" do
      expect { token.redeem!(merchant: merchant) }.to raise_error(RedemptionToken::AlreadyRedeemed)
    end

    it "never charges the student a second time" do
      expect { token.redeem!(merchant: merchant) }.to raise_error(RedemptionToken::AlreadyRedeemed)

      expect(wallet.reload.balance).to eq(200)
      expect(Transaction.count).to eq(0)
    end
  end

  describe ".well_formed?" do
    it "accepts letters and digits" do
      expect(RedemptionToken.well_formed?("VALID123")).to be(true)
      expect(RedemptionToken.well_formed?("a1B2c3")).to be(true)
    end

    it "rejects blank input and special characters" do
      [ nil, "", "   ", "!!!###", "AB CD", "A-B", "<script>" ].each do |code|
        expect(RedemptionToken.well_formed?(code)).to be(false), "expected #{code.inspect} to be rejected"
      end
    end
  end

  describe ".for_tenant" do
    it "returns only tokens held by students of that campus" do
      other_tenant = Tenant.create!(name: "NYU Abu Dhabi")
      abroad = User.create!(email: "ada@nyu.edu", password: "password123", tenant: other_tenant)
      local_token = build_token(code: "LOCAL1").tap(&:save!)
      RedemptionToken.create!(user: abroad, code: "ABROAD1", amount: 10)

      expect(RedemptionToken.for_tenant(tenant)).to contain_exactly(local_token)
    end
  end

  # Pay in store: a student makes a short one-time code to show at a campus shop.
  describe ".issue" do
    let!(:wallet) { Wallet.create!(user: student, balance: 100) }

    it "makes an 8-character code that is easy to read out, valid for 10 minutes" do
      freeze_time do
        token = RedemptionToken.issue(user: student, amount: 20)

        expect(token).to be_persisted
        expect(token.code).to match(/\A[A-HJ-NP-Z2-9]{8}\z/)
        expect(token.expires_at).to eq(10.minutes.from_now)
        expect(token).to be_active
      end
    end

    it "cancels the student's older unused code" do
      old = RedemptionToken.issue(user: student, amount: 20)
      RedemptionToken.issue(user: student, amount: 30)

      expect(old.reload.status).to eq("cancelled")
      expect(old).not_to be_active
    end

    it "refuses an amount the student cannot cover, and keeps the older code" do
      old = RedemptionToken.issue(user: student, amount: 20)
      token = RedemptionToken.issue(user: student, amount: 150)

      expect(token).not_to be_persisted
      expect(token.errors.full_messages).to include("You only have 100 credits")
      expect(old.reload).to be_active
    end

    it "refuses an amount that is not a positive whole number" do
      expect(RedemptionToken.issue(user: student, amount: 0)).not_to be_persisted
      expect(RedemptionToken.issue(user: student, amount: "abc")).not_to be_persisted
    end
  end

  describe "#expired?" do
    it "is true once the code is past its 10 minutes, and never for codes without an expiry" do
      token = build_token(expires_at: 1.minute.ago).tap(&:save!)

      expect(token).to be_expired
      expect(token).not_to be_active
      expect(build_token(expires_at: nil)).not_to be_expired
    end
  end

  describe ".find_by_code" do
    it "ignores upper and lower case, since staff may type the code" do
      token = build_token(code: "K7Q2M9XA").tap(&:save!)

      expect(RedemptionToken.find_by_code("k7q2m9xa")).to eq(token)
    end
  end
end
