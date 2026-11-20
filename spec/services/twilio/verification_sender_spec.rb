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
end
