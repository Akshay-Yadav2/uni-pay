require "rails_helper"
require "support/fake_stripe_gateway"

RSpec.describe "Stripe event webhook", type: :request do
  let(:secret) { "whsec_test_secret" }
  let(:student) { User.create!(name: "Fiona Free", email: "ff1000@nyu.edu", password: "password123") }

  before { VipCardCheckout.webhook_secret = secret }
  after { VipCardCheckout.webhook_secret = nil }

  def event_for(session, type: "checkout.session.completed")
    { id: "evt_test", object: "event", type: type, data: { object: session.to_hash } }
  end

  def post_event(payload, signature: :valid)
    body = payload.to_json
    headers = { "CONTENT_TYPE" => "application/json" }
    unless signature.nil?
      timestamp = Time.now.to_i
      headers["HTTP_STRIPE_SIGNATURE"] =
        if signature == :valid
          "t=#{timestamp},v1=#{Stripe::Webhook::Signature.compute_signature(Time.at(timestamp), body, secret)}"
        else
          signature
        end
    end

    post webhooks_stripe_events_path, params: body, headers: headers
  end

  it "upgrades the student when Stripe reports a paid VIP checkout" do
    post_event(event_for(FakeStripeGateway.session(id: "cs_test_paid", user: student)))

    expect(response).to have_http_status(:ok)
    expect(student.reload).to be_vip
  end

  it "adds the credits when Stripe reports a paid Add money checkout" do
    post_event(event_for(FakeStripeGateway.top_up_session(id: "cs_test_top_up", user: student, dollars: 5)))

    expect(response).to have_http_status(:ok)
    expect(student.wallet!.reload.balance).to eq(50)
    expect(student.reload).not_to be_vip
  end

  it "adds the credits only once when the student also came back to the success page" do
    session = FakeStripeGateway.top_up_session(id: "cs_test_top_up", user: student, dollars: 5)
    CardTopUp.new(gateway: nil).fulfill(session)

    post_event(event_for(session))

    expect(student.wallet!.reload.balance).to eq(50)
  end

  it "accepts other events without changing anyone" do
    post_event(event_for(FakeStripeGateway.session(id: "cs_test_paid", user: student), type: "checkout.session.expired"))

    expect(response).to have_http_status(:ok)
    expect(student.reload).not_to be_vip
  end

  it "rejects an event with a bad signature" do
    post_event(event_for(FakeStripeGateway.session(id: "cs_test_paid", user: student)), signature: "t=1,v1=forged")

    expect(response).to have_http_status(:bad_request)
    expect(student.reload).not_to be_vip
    expect(AuditLog.for_event("stripe_webhook_rejected").count).to eq(1)
  end

  it "rejects an event with no signature" do
    post_event(event_for(FakeStripeGateway.session(id: "cs_test_paid", user: student)), signature: nil)

    expect(response).to have_http_status(:bad_request)
    expect(student.reload).not_to be_vip
  end

  it "rejects every event while no webhook secret is set" do
    VipCardCheckout.webhook_secret = nil
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("STRIPE_WEBHOOK_SECRET").and_return(nil)
    body = event_for(FakeStripeGateway.session(id: "cs_test_paid", user: student)).to_json
    timestamp = Time.now.to_i
    signature = Stripe::Webhook::Signature.compute_signature(Time.at(timestamp), body, "")

    post webhooks_stripe_events_path, params: body,
         headers: { "CONTENT_TYPE" => "application/json", "HTTP_STRIPE_SIGNATURE" => "t=#{timestamp},v1=#{signature}" }

    expect(response).to have_http_status(:bad_request)
    expect(student.reload).not_to be_vip
  end
end
