require "rails_helper"

RSpec.describe TokenCheckout do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:merchant) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }
  let(:student) { User.create!(email: "maya@nyu.edu", password: "password123", tenant: tenant) }
  let!(:wallet) { Wallet.create!(user: student, balance: 200) }

  def scan(code)
    TokenCheckout.new(merchant: merchant, code: code).call
  end

  it "succeeds for a valid unused token" do
    RedemptionToken.create!(user: student, code: "VALID123", amount: 50)

    result = scan("VALID123")

    expect(result).to be_success
    expect(result.message).to eq("Token successfully redeemed.")
    expect(wallet.reload.balance).to eq(150)
  end

  it "fails with a format error for a blank scan" do
    result = scan(nil)

    expect(result).not_to be_success
    expect(result.message).to eq("Invalid QR format.")
  end

  it "fails when no token has that code" do
    expect(scan("NOSUCH999").message).to eq("Token not found.")
  end

  it "fails for a token that was already redeemed" do
    RedemptionToken.create!(user: student, code: "USED456", amount: 50, status: "redeemed")

    expect(scan("USED456").message).to eq("Token already redeemed.")
    expect(wallet.reload.balance).to eq(200)
  end

  it "fails when the student cannot cover the token" do
    RedemptionToken.create!(user: student, code: "BIGSPEND1", amount: 500)

    expect(scan("BIGSPEND1").message).to eq("Student does not have enough credits.")
  end

  describe "for API clients" do
    it "hands back the completed payment when the token is redeemed" do
      RedemptionToken.create!(user: student, code: "VALID123", amount: 50)

      payment = scan("VALID123").payment

      expect(payment).to have_attributes(amount: 50, status: "completed", merchant: merchant, user: student)
    end

    it "has no error code on success" do
      RedemptionToken.create!(user: student, code: "VALID123", amount: 50)

      expect(scan("VALID123").code).to be_nil
    end

    it "names each kind of failure with a code and has no payment" do
      RedemptionToken.create!(user: student, code: "USED456", amount: 50, status: "redeemed")
      RedemptionToken.create!(user: student, code: "BIGSPEND1", amount: 500)

      expect(scan(nil).code).to eq(:blank)
      expect(scan("bad code!").code).to eq(:invalid_format)
      expect(scan("NOSUCH999").code).to eq(:not_found)
      expect(scan("USED456").code).to eq(:already_redeemed)
      expect(scan("BIGSPEND1").code).to eq(:insufficient_credits)
      expect(scan("NOSUCH999").payment).to be_nil
    end
  end

  describe "Pay in store codes" do
    it "asks for a code when the box is left blank" do
      result = scan("   ")

      expect(result).not_to be_success
      expect(result.code).to eq(:blank)
      expect(result.message).to eq("Enter a token code.")
    end

    it "accepts a code typed in lower case" do
      token = RedemptionToken.issue(user: student, amount: 20)

      expect(scan(token.code.downcase)).to be_success
      expect(wallet.reload.balance).to eq(180)
    end

    it "refuses an expired code without charging the student" do
      token = RedemptionToken.issue(user: student, amount: 20)

      travel 11.minutes do
        result = scan(token.code)

        expect(result.code).to eq(:expired)
        expect(result.message).to eq("This code has expired. Ask the student for a new one.")
      end
      expect(wallet.reload.balance).to eq(200)
      expect(token.reload.status).to eq("unused")
    end

    it "refuses a code the student replaced with a newer one" do
      old = RedemptionToken.issue(user: student, amount: 20)
      RedemptionToken.issue(user: student, amount: 30)

      result = scan(old.code)

      expect(result.code).to eq(:cancelled)
      expect(result.message).to eq("This code is no longer valid. Ask the student for a new one.")
      expect(wallet.reload.balance).to eq(200)
    end
  end
end
