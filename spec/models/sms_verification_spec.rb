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

  context "when Twilio Verify issues and checks the code" do
    let(:verify_client) do
      Class.new do
        attr_reader :checks
        attr_accessor :failing

        def initialize = (@checks = [])

        def issues_own_codes? = true

        def check_code(to:, code:)
          raise Twilio::VerifyClient::DeliveryError, "HTTP 503" if failing

          @checks << { to: to, code: code }
          code == "424242"
        end
      end.new
    end
    let(:verification) { SmsVerification.issue_for_provider(transfer, "VE123") }

    before { Twilio::VerificationSender.client = verify_client }
    after { Twilio::VerificationSender.client = nil }

    it "keeps no code digest, because the app never saw the code" do
      expect(verification).to have_attributes(code_digest: nil, checked_by_provider: true, provider_sid: "VE123")
    end

    it "still keeps the last four digits and the ten minute expiry" do
      expect(verification.phone_last_four).to eq("1234")
      expect(verification.expires_at).to be_within(5.seconds).of(10.minutes.from_now)
    end

    it "asks Twilio whether the code is right, for the sender's full number" do
      expect(verification.verify("424242")).to eq(:ok)
      expect(verify_client.checks).to eq([ { to: "+15550001234", code: "424242" } ])
      expect(verification.verified_at).to be_present
    end

    it "counts a code Twilio rejects as a wrong attempt" do
      expect(verification.verify("000000")).to eq(:invalid)
      expect(verification.reload.attempts).to eq(1)
    end

    it "locks after three wrong codes, before Twilio's own limit of five" do
      2.times { verification.verify("000000") }

      expect(verification.verify("000000")).to eq(:locked)
    end

    it "does not ask Twilio at all once the code has expired" do
      verification.update!(expires_at: 1.minute.ago)

      expect(verification.verify("424242")).to eq(:expired)
      expect(verify_client.checks).to be_empty
    end

    it "reports Twilio being down without spending one of the student's attempts" do
      verify_client.failing = true

      expect(verification.verify("424242")).to eq(:unavailable)
      expect(verification.reload.attempts).to eq(0)
    end
  end
end
