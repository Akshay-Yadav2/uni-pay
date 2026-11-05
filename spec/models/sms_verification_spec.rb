require "rails_helper"

RSpec.describe SmsVerification, type: :model do
  let(:tenant) { Tenant.create!(name: "NYU Tandon", sms_verification_threshold: 500) }

  let(:sender) do
    User.create!(
      email: "sender@nyu.edu",
      password: "password123",
      tenant: tenant,
      phone_number: "+15550001234",
      phone_verified_at: Time.current
    )
  end

  let(:recipient) { User.create!(email: "recipient@nyu.edu", password: "password123", tenant: tenant) }
  let(:transfer) { Transfer.create!(sender: sender, recipient: recipient, amount: 750) }

  describe ".issue_for" do
    it "stores a digest of the code rather than the code itself" do
      verification = SmsVerification.issue_for(transfer, "123456")

      expect(verification.code_digest).not_to eq("123456")
      expect(verification.code_digest).to eq(SmsVerification.digest("123456"))
    end

    it "keeps only the last four digits of the sender's phone number" do
      verification = SmsVerification.issue_for(transfer, "123456")

      expect(verification.phone_last_four).to eq("1234")
      expect(verification.masked_destination).to eq("***-***-1234")
    end

    it "expires the code ten minutes from now" do
      verification = SmsVerification.issue_for(transfer, "123456")

      expect(verification.expires_at).to be_within(5.seconds).of(10.minutes.from_now)
      expect(verification).not_to be_expired
    end
  end

  describe "#verify" do
    let(:verification) { SmsVerification.issue_for(transfer, "123456") }

    it "accepts the correct code and records when it was verified" do
      expect(verification.verify("123456")).to eq(:ok)
      expect(verification.verified_at).to be_present
    end

    it "rejects an incorrect code and counts the attempt" do
      expect(verification.verify("000000")).to eq(:invalid)
      expect(verification.reload.attempts).to eq(1)
    end

    it "locks the verification after three incorrect attempts" do
      2.times { verification.verify("000000") }

      expect(verification.verify("000000")).to eq(:locked)
      expect(verification).to be_locked
    end

    it "refuses a code that has already expired" do
      verification.update!(expires_at: 1.minute.ago)

      expect(verification.verify("123456")).to eq(:expired)
      expect(verification.verified_at).to be_nil
    end
  end
end
