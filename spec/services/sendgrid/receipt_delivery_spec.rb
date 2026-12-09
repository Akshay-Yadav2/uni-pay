require "rails_helper"

RSpec.describe Sendgrid::ReceiptDelivery do
  let(:tenant) { Tenant.create!(name: "NYU Tandon", time_zone: "America/New_York") }
  let(:student) { User.create!(name: "Riyansh Sachdev", email: "rs10248@nyu.edu", password: "password123", tenant: tenant) }
  let(:merchant) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }

  let(:transaction) do
    Transaction.create!(user: student, merchant: merchant, kind: "redemption", amount: 50, status: "completed")
  end

  let(:receipt) { Receipt.create!(payment_transaction: transaction, recipient_email: student.email) }

  let(:client) do
    Class.new do
      attr_reader :sent

      def initialize = @sent = []

      def send_mail(to:, subject:, body:)
        @sent << { to: to, subject: subject, body: body }
        Struct.new(:message_id).new("sg-msg-1")
      end
    end.new
  end

  before { described_class.client = client }
  after { described_class.client = nil }

  describe "when SendGrid accepts the mail" do
    it "marks the receipt sent and stores the provider message id" do
      described_class.new(receipt).call

      expect(receipt.reload.status).to eq("sent")
      expect(receipt.provider_message_id).to eq("sg-msg-1")
    end

    it "addresses it to the student with a subject naming the amount" do
      described_class.new(receipt).call

      expect(client.sent.last[:to]).to eq("rs10248@nyu.edu")
      expect(client.sent.last[:subject]).to eq("Receipt for your redemption of 50 credits")
    end

    it "shows the merchant and the transaction reference in the body" do
      described_class.new(receipt).call

      expect(client.sent.last[:body]).to include("Tandon Cafe")
      expect(client.sent.last[:body]).to include(transaction.reference)
    end

    it "lays out a full receipt, one line per detail, so the email itself is the receipt" do
      transaction.update!(created_at: Time.utc(2026, 12, 9, 3, 46))
      described_class.new(receipt).call

      html = Nokogiri::HTML(client.sent.last[:body])
      lines = html.css("table tr").to_h { |row| row.css("th, td").map { |cell| cell.text.squish } }
      expect(lines).to include(
        "Receipt number" => transaction.reference,
        "Date" => "December 8, 2026 at 10:46 PM EST",
        "Paid to" => "Tandon Cafe",
        "Campus" => "NYU Tandon",
        "Type" => "Redemption",
        "Status" => "Completed",
        "Student" => "Riyansh Sachdev (rs10248@nyu.edu)",
        "Total" => "50 credits"
      )
    end

    it "links to the student's receipts page in the app" do
      described_class.new(receipt).call

      link = Nokogiri::HTML(client.sent.last[:body]).at_css("a[href$='/receipts']")
      expect(link&.text).to eq("See all your receipts")
    end
  end

  describe "when SendGrid rejects the mail" do
    before do
      def client.send_mail(to:, subject:, body:) = raise(StandardError, "HTTP 502 from SendGrid")
    end

    it "marks the receipt failed and keeps the provider error" do
      described_class.new(receipt).call

      expect(receipt.reload.status).to eq("failed")
      expect(receipt.error_message).to include("502")
    end

    it "leaves the transaction itself completed" do
      described_class.new(receipt).call

      expect(transaction.reload.status).to eq("completed")
    end

    it "does not raise, so a failed receipt never takes the transaction down with it" do
      expect { described_class.new(receipt).call }.not_to raise_error
    end
  end

  describe "when the address has already bounced" do
    before do
      SuppressedEmail.create!(address: student.email, reason: "bounce", suppressed_at: Time.current)
    end

    it "does not hand anything to SendGrid" do
      described_class.new(receipt).call

      expect(client.sent).to be_empty
    end

    it "marks the receipt failed and says why" do
      described_class.new(receipt).call

      expect(receipt.reload.status).to eq("failed")
      expect(receipt.error_message).to include("address suppressed")
    end
  end

  describe "audit trail" do
    it "logs each receipt email SendGrid accepts" do
      described_class.new(receipt).call

      entry = AuditLog.find_by!(event: "email.sent")
      expect(entry).to have_attributes(user: student, record_type: "Receipt", record_id: receipt.id)
      expect(entry.audited_changes).to eq("provider_message_id" => "sg-msg-1")
    end

    it "logs a receipt email that could not be sent, with the reason" do
      def client.send_mail(**) = raise(StandardError, "HTTP 500 from SendGrid")
      described_class.new(receipt).call

      entry = AuditLog.find_by!(event: "email.failed")
      expect(entry.audited_changes).to eq("error" => "HTTP 500 from SendGrid")
    end
  end
end
