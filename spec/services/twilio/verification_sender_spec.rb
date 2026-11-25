require "rails_helper"

RSpec.describe Twilio::VerificationSender do
  let(:tenant) { Tenant.create!(name: "NYU Tandon", sms_verification_threshold: 300) }
  let(:sender) do
    User.create!(email: "sender@nyu.edu", password: "password123", tier: "vip", tenant: tenant,
                 phone_number: "+15550001234", phone_verified_at: Time.current)
  end
  let(:recipient) { User.create!(email: "hena@nyu.edu", password: "password123", tenant: tenant) }
  let(:transfer) { Transfer.create!(sender: sender, recipient: recipient, amount: 400) }

  let(:client) do
    Class.new do
      def deliver(to:, body:) = Struct.new(:sid).new("SM123")
    end.new
  end

  before { described_class.client = client }
  after { described_class.client = nil }

  it "logs each SMS code sent, without the phone number" do
    described_class.new(transfer).call

    entry = AuditLog.find_by!(event: "sms.sent")
    expect(entry).to have_attributes(user: sender, record_type: "Transfer", record_id: transfer.id)
    expect(entry.audited_changes).to eq("provider_sid" => "SM123")
    expect(entry.audited_changes.to_s).not_to include("5550001234")
  end

  it "logs a failed SMS with the provider error" do
    def client.deliver(**) = raise(StandardError, "HTTP 503 from Twilio")

    expect(described_class.new(transfer).call.ok?).to be(false)
    expect(AuditLog.find_by!(event: "sms.failed").audited_changes).to eq("error" => "HTTP 503 from Twilio")
  end

  context "when the client issues its own codes (Twilio Verify)" do
    let(:client) do
      Class.new do
        attr_reader :started, :delivered

        def initialize
          @started = []
          @delivered = []
        end

        def issues_own_codes? = true

        def start_verification(to:)
          @started << to
          Struct.new(:sid).new("VE123")
        end

        def deliver(**options) = @delivered << options
      end.new
    end

    it "asks Twilio to text its own code to the sender" do
      expect(described_class.new(transfer).call.ok?).to be(true)
      expect(client.started).to eq([ "+15550001234" ])
    end

    it "never texts an app-generated code" do
      described_class.new(transfer).call

      expect(client.delivered).to be_empty
    end

    it "records a verification that Twilio will check, with Twilio's sid" do
      described_class.new(transfer).call

      expect(transfer.reload.sms_verification)
        .to have_attributes(checked_by_provider: true, code_digest: nil, provider_sid: "VE123")
    end

    it "logs the send under the same audit event" do
      described_class.new(transfer).call

      expect(AuditLog.find_by!(event: "sms.sent").audited_changes).to eq("provider_sid" => "VE123")
    end

    it "reports a failure and leaves no verification behind when Twilio refuses" do
      def client.start_verification(**) = raise(Twilio::VerifyClient::DeliveryError, "HTTP 403")

      expect(described_class.new(transfer).call.ok?).to be(false)
      expect(transfer.reload.sms_verification).to be_nil
    end
  end
end
