require "rails_helper"

RSpec.describe PhoneVerification, type: :model do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:user) { User.create!(email: "student@nyu.edu", password: "password123", tenant: tenant) }

  describe ".issue" do
    let(:verification) { described_class.issue(user, "+19295550100", code: "123456", provider_sid: "SM1") }

    it "stores a digest of the code, never the code" do
      expect(verification.code_digest).not_to include("123456")
      expect(verification.verify("123456")).to eq(:ok)
    end

    it "expires in ten minutes" do
      expect(verification.expires_at).to be_within(5.seconds).of(10.minutes.from_now)
    end

    it "keeps no digest when Twilio Verify made the code" do
      provider_checked = described_class.issue(user, "+19295550100", code: nil, provider_sid: "VE1")

      expect(provider_checked).to have_attributes(code_digest: nil, checked_by_provider: true)
    end
  end

  it "masks all but the last four digits" do
    verification = described_class.issue(user, "+19295550100", code: "123456", provider_sid: "SM1")

    expect(verification.masked_destination).to eq("***-***-0100")
  end

  describe ".too_soon_for?" do
    it "is true within a minute of the user's last code" do
      described_class.issue(user, "+19295550100", code: "123456", provider_sid: "SM1")

      expect(described_class.too_soon_for?(user)).to be(true)
    end

    it "is false once a minute has passed" do
      described_class.issue(user, "+19295550100", code: "123456", provider_sid: "SM1")

      travel 61.seconds do
        expect(described_class.too_soon_for?(user)).to be(false)
      end
    end

    it "only looks at the user's own codes" do
      other = User.create!(email: "other@nyu.edu", password: "password123", tenant: tenant)
      described_class.issue(other, "+19295550199", code: "123456", provider_sid: "SM1")

      expect(described_class.too_soon_for?(user)).to be(false)
    end
  end

  describe "#confirm!" do
    it "verifies the code and saves the number on the user as verified" do
      verification = described_class.issue(user, "+19295550100", code: "123456", provider_sid: "SM1")

      expect(verification.confirm!("123456")).to eq(:ok)
      expect(user.reload).to have_attributes(phone_number: "+19295550100")
      expect(user).to be_phone_verified
    end

    it "leaves the user's number alone when the code is wrong" do
      verification = described_class.issue(user, "+19295550100", code: "123456", provider_sid: "SM1")

      expect(verification.confirm!("000000")).to eq(:invalid)
      expect(user.reload.phone_number).to be_nil
    end
  end
end
