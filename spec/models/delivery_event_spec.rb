require "rails_helper"

RSpec.describe DeliveryEvent, type: :model do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:student) { User.create!(email: "rs10248@nyu.edu", password: "password123", tenant: tenant) }
  let(:merchant) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }

  let(:transaction) do
    Transaction.create!(user: student, merchant: merchant, kind: "redemption", amount: 50, status: "completed")
  end

  let(:receipt) do
    Receipt.create!(payment_transaction: transaction, recipient_email: student.email, status: "sent",
                    provider_message_id: "msg-abc-123", sent_at: Time.current)
  end

  def build_event(attrs = {})
    DeliveryEvent.new({
      receipt: receipt,
      provider_message_id: "msg-abc-123",
      event_type: "delivered",
      occurred_at: Time.current,
      payload: { "event" => "delivered" }
    }.merge(attrs))
  end

  describe "validations" do
    it "is valid with a message id and an event type" do
      expect(build_event).to be_valid
    end

    it "needs the provider message id it arrived with" do
      expect(build_event(provider_message_id: nil)).not_to be_valid
    end

    it "needs an event type" do
      expect(build_event(event_type: nil)).not_to be_valid
    end

    it "may exist without a receipt, for a message id we do not know" do
      expect(build_event(receipt: nil)).to be_valid
    end
  end

  describe "#delivery_status" do
    it "maps the delivery outcomes SendGrid reports" do
      expect(build_event(event_type: "delivered").delivery_status).to eq("delivered")
      expect(build_event(event_type: "deferred").delivery_status).to eq("deferred")
      expect(build_event(event_type: "bounce").delivery_status).to eq("bounced")
      expect(build_event(event_type: "dropped").delivery_status).to eq("dropped")
    end

    it "ignores engagement events, which say nothing about delivery" do
      expect(build_event(event_type: "open").delivery_status).to be_nil
      expect(build_event(event_type: "click").delivery_status).to be_nil
    end
  end

  describe "#hard_bounce?" do
    it "is true for a bounce and false for anything else" do
      expect(build_event(event_type: "bounce")).to be_hard_bounce
      expect(build_event(event_type: "deferred")).not_to be_hard_bounce
    end
  end
end
