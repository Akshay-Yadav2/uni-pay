require "rails_helper"

RSpec.describe "SendGrid event webhook", type: :request do
  let(:signer) { Sendgrid::EventSigner.generate }
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:student) { User.create!(email: "rs10248@nyu.edu", password: "password123", tenant: tenant) }
  let(:merchant) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }

  let!(:receipt) do
    transaction = Transaction.create!(user: student, merchant: merchant, kind: "redemption", amount: 50,
                                      status: "completed")
    Receipt.create!(payment_transaction: transaction, recipient_email: student.email, status: "sent",
                    provider_message_id: "msg-abc-123", sent_at: Time.current)
  end

  before { Sendgrid::SignatureVerifier.public_key = signer.public_key }
  after { Sendgrid::SignatureVerifier.public_key = nil }

  def events(type = "delivered", message_id = "msg-abc-123")
    [ { "sg_message_id" => message_id, "event" => type, "email" => "rs10248@nyu.edu",
        "timestamp" => Time.current.to_i } ]
  end

  def post_events(payload, signature: :valid, timestamp: Time.current)
    body = payload.to_json
    headers = { "CONTENT_TYPE" => "application/json" }

    unless signature.nil?
      headers["HTTP_X_TWILIO_EMAIL_EVENT_WEBHOOK_TIMESTAMP"] = timestamp.to_i.to_s
      headers["HTTP_X_TWILIO_EMAIL_EVENT_WEBHOOK_SIGNATURE"] =
        signature == :valid ? signer.sign(body, timestamp.to_i) : signature
    end

    post webhooks_sendgrid_events_path, params: body, headers: headers
  end

  it "matches SendGrid's sg_message_id, which adds a filter suffix to the X-Message-Id it sent" do
    post_events(events("delivered", "msg-abc-123.filterdrecv-5bd68b8c9-2n4f8-1-6564E3B1-6.0"))

    expect(response).to have_http_status(:ok)
    expect(receipt.reload.delivery_status).to eq("delivered")
  end

  it "accepts a correctly signed event and records the delivery status" do
    post_events(events)

    expect(response).to have_http_status(:ok)
    expect(receipt.reload.delivery_status).to eq("delivered")
  end

  it "turns away a post with no signature and changes nothing" do
    post_events(events, signature: nil)

    expect(response).to have_http_status(:forbidden)
    expect(receipt.reload.delivery_status).to eq("unknown")
    expect(DeliveryEvent.count).to eq(0)
  end

  it "turns away a post whose signature does not match" do
    post_events(events, signature: "not-a-real-signature")

    expect(response).to have_http_status(:forbidden)
    expect(receipt.reload.delivery_status).to eq("unknown")
  end

  it "records a rejected post in the audit log" do
    expect { post_events(events, signature: "not-a-real-signature") }
      .to change { AuditLog.where(event: "sendgrid_webhook_rejected").count }.by(1)
  end

  it "turns away a replayed post signed eleven minutes ago" do
    post_events(events, timestamp: 11.minutes.ago)

    expect(response).to have_http_status(:forbidden)
    expect(receipt.reload.delivery_status).to eq("unknown")
  end

  it "acknowledges an event for a message id it does not know" do
    post_events(events("delivered", "msg-does-not-exist"))

    expect(response).to have_http_status(:ok)
    expect(receipt.reload.delivery_status).to eq("unknown")
  end
end
