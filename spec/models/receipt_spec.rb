require "rails_helper"

RSpec.describe Receipt, type: :model do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:student) { User.create!(email: "student@nyu.edu", password: "password123", tenant: tenant) }
  let(:merchant) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }

  let(:transaction) do
    Transaction.create!(user: student, merchant: merchant, kind: "redemption", amount: 50, status: "completed")
  end

  def build_receipt(attrs = {})
    Receipt.new({ payment_transaction: transaction, recipient_email: student.email }.merge(attrs))
  end

  describe "validations" do
    it "is valid with a transaction and a recipient address" do
      expect(build_receipt).to be_valid
    end

    it "requires somewhere to send it" do
      expect(build_receipt(recipient_email: nil)).not_to be_valid
    end

    it "rejects a status it does not recognise" do
      expect(build_receipt(status: "posted")).not_to be_valid
    end

    it "starts out pending" do
      expect(build_receipt.status).to eq("pending")
    end
  end

  describe "#mark_sent!" do
    it "records the provider id and the time it went out" do
      receipt = build_receipt.tap(&:save!)

      receipt.mark_sent!("msg-123")

      expect(receipt.status).to eq("sent")
      expect(receipt.provider_message_id).to eq("msg-123")
      expect(receipt.sent_at).to be_present
    end
  end

  describe "#mark_failed!" do
    it "keeps the provider error so it can be shown in the history" do
      receipt = build_receipt.tap(&:save!)

      receipt.mark_failed!(StandardError.new("HTTP 502 from SendGrid"))

      expect(receipt.status).to eq("failed")
      expect(receipt.error_message).to include("502")
      expect(receipt.sent_at).to be_nil
    end
  end

  describe "the daily re-send cap" do
    it "counts re-sends made today for a transaction" do
      build_receipt(resend_count: 2, status: "sent").tap(&:save!)
      build_receipt(resend_count: 1, status: "sent").tap(&:save!)

      expect(Receipt.resends_today_for(transaction)).to eq(3)
    end

    it "ignores re-sends from previous days" do
      old = build_receipt(resend_count: 4, status: "sent").tap(&:save!)
      old.update_column(:created_at, 2.days.ago)

      expect(Receipt.resends_today_for(transaction)).to eq(0)
    end

    it "allows a re-send below the cap and refuses one at the cap" do
      expect(Receipt.resend_allowed_for?(transaction)).to be(true)

      build_receipt(resend_count: Receipt::MAX_RESENDS_PER_DAY, status: "sent").tap(&:save!)

      expect(Receipt.resend_allowed_for?(transaction)).to be(false)
    end
  end
end
