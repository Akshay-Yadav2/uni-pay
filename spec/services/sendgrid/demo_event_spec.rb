require "rails_helper"

RSpec.describe Sendgrid::DemoEvent do
  let(:tenant) { Tenant.create!(name: "NYU Tandon", time_zone: "America/New_York") }
  let(:student) do
    User.create!(email: "rs10248@nyu.edu", password: "password123", tenant: tenant, email_confirmed_at: Time.current)
  end
  let(:merchant) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }
  let(:payment) { Transaction.create!(user: student, merchant: merchant, kind: "redemption", amount: 50, status: "completed") }
  let!(:receipt) do
    Receipt.create!(payment_transaction: payment, recipient_email: student.email, status: "sent",
                    provider_message_id: "abc123@mail.gmail.com", sent_at: Time.current)
  end

  it "posts a signed SendGrid event through the real webhook and updates the newest sent receipt" do
    result = described_class.new(event: "delivered").call

    expect(result).to be_ok
    expect(result.http_status).to eq(200)
    expect(receipt.reload.delivery_status).to eq("delivered")
    expect(result.message).to include("Delivered")
  end

  it "sends SendGrid's own payload shape, with the filter-suffixed message id" do
    described_class.new(event: "delivered").call

    payload = DeliveryEvent.last.payload
    expect(payload).to include("event" => "delivered", "email" => "rs10248@nyu.edu")
    expect(payload["sg_message_id"]).to start_with("abc123@mail.gmail.com.filter")
    expect(payload.keys).to include("sg_event_id", "timestamp", "smtp-id")
  end

  it "can bounce a receipt, which also suppresses the address" do
    described_class.new(event: "bounce").call

    expect(receipt.reload.delivery_status).to eq("bounced")
    expect(SuppressedEmail.where(address: "rs10248@nyu.edu")).to exist
  end

  it "targets a specific receipt when given its id" do
    other = Receipt.create!(payment_transaction: payment, recipient_email: student.email, status: "sent",
                            provider_message_id: "other@mail.gmail.com", sent_at: 1.hour.ago)

    described_class.new(event: "delivered", receipt_id: other.id).call

    expect(other.reload.delivery_status).to eq("delivered")
    expect(receipt.reload.delivery_status).to eq("unknown")
  end

  it "puts back whatever public key was configured before" do
    Sendgrid::SignatureVerifier.public_key = "configured-key"

    described_class.new(event: "delivered").call

    expect(Sendgrid::SignatureVerifier.public_key).to eq("configured-key")
  ensure
    Sendgrid::SignatureVerifier.public_key = nil
  end

  it "refuses an event name SendGrid does not send for deliveries" do
    result = described_class.new(event: "exploded").call

    expect(result).not_to be_ok
    expect(result.message).to include("delivered, deferred, bounce or dropped")
  end

  it "explains what to do when there is no sent receipt yet" do
    receipt.destroy!

    result = described_class.new(event: "delivered").call

    expect(result).not_to be_ok
    expect(result.message).to include("No sent receipt")
  end
end
