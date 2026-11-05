require "rails_helper"

RSpec.describe Sendgrid::EventIngest do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:student) { User.create!(email: "rs10248@nyu.edu", password: "password123", tenant: tenant) }
  let(:merchant) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }

  def receipt_with(message_id)
    transaction = Transaction.create!(user: student, merchant: merchant, kind: "redemption", amount: 50,
                                      status: "completed")
    Receipt.create!(payment_transaction: transaction, recipient_email: student.email, status: "sent",
                    provider_message_id: message_id, sent_at: Time.current)
  end

  def event(message_id, type, reason: nil)
    { "sg_message_id" => message_id, "event" => type, "email" => student.email,
      "timestamp" => Time.current.to_i, "reason" => reason }.compact
  end

  it "records the delivery status on the receipt the event refers to" do
    receipt = receipt_with("msg-abc-123")

    described_class.new([ event("msg-abc-123", "delivered") ]).call

    expect(receipt.reload.delivery_status).to eq("delivered")
    expect(receipt.delivery_status_at).to be_present
  end

  it "keeps the event itself for support to look at later" do
    receipt_with("msg-abc-123")

    expect { described_class.new([ event("msg-abc-123", "delivered") ]).call }
      .to change(DeliveryEvent, :count).by(1)
  end

  it "applies every event in a batch to its own receipt" do
    first = receipt_with("msg-abc-123")
    second = receipt_with("msg-def-456")

    described_class.new([ event("msg-abc-123", "delivered"), event("msg-def-456", "deferred") ]).call

    expect(first.reload.delivery_status).to eq("delivered")
    expect(second.reload.delivery_status).to eq("deferred")
  end

  it "suppresses the address on a hard bounce" do
    receipt = receipt_with("msg-abc-123")

    described_class.new([ event("msg-abc-123", "bounce", reason: "550 mailbox unavailable") ]).call

    expect(receipt.reload.delivery_status).to eq("bounced")
    expect(SuppressedEmail.suppressed?(student.email)).to be(true)
  end

  it "does not suppress an address for a soft deferral" do
    receipt_with("msg-abc-123")

    described_class.new([ event("msg-abc-123", "deferred") ]).call

    expect(SuppressedEmail.suppressed?(student.email)).to be(false)
  end

  it "leaves engagement events alone rather than overwriting the delivery status" do
    receipt = receipt_with("msg-abc-123")
    described_class.new([ event("msg-abc-123", "delivered") ]).call

    described_class.new([ event("msg-abc-123", "open") ]).call

    expect(receipt.reload.delivery_status).to eq("delivered")
  end

  it "acknowledges an event for a message id it has never seen without blowing up" do
    expect { described_class.new([ event("msg-does-not-exist", "delivered") ]).call }
      .to change(DeliveryEvent, :count).by(1)
    expect(Receipt.count).to eq(0)
  end

  it "suppresses an address only once however many bounces arrive" do
    receipt_with("msg-abc-123")

    2.times { described_class.new([ event("msg-abc-123", "bounce", reason: "550") ]).call }

    expect(SuppressedEmail.where(address: student.email).count).to eq(1)
  end
end
