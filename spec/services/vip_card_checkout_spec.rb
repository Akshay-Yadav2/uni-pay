require "rails_helper"
require "support/fake_stripe_gateway"

RSpec.describe VipCardCheckout do
  let(:gateway) { FakeStripeGateway.new }
  let(:student) { User.create!(name: "Fiona Free", email: "ff1000@nyu.edu", password: "password123") }
  let(:checkout) { described_class.new(gateway: gateway) }

  it "charges $1.99" do
    expect(described_class::PRICE_CENTS).to eq(199)
  end

  describe "#available?" do
    it "is true when a Stripe gateway is set up" do
      expect(checkout).to be_available
    end

    it "is false without one" do
      expect(described_class.new(gateway: nil)).not_to be_available
    end
  end

  describe "#start" do
    def start
      checkout.start(user: student, success_url: "https://pay.test/success", cancel_url: "https://pay.test/membership")
    end

    it "returns the Stripe Checkout page to send the student to" do
      expect(start).to eq(FakeStripeGateway::CHECKOUT_URL)
    end

    it "asks Stripe for a one-time $1.99 payment tied to the student" do
      start

      params = gateway.created.last
      expect(params).to include(mode: "payment", client_reference_id: student.id.to_s,
                                success_url: "https://pay.test/success", cancel_url: "https://pay.test/membership")
      expect(params[:metadata]).to eq(purpose: "vip_upgrade", user_id: student.id.to_s)
      expect(params[:line_items]).to eq([
        { quantity: 1, price_data: { currency: "usd", unit_amount: 199, product_data: { name: "NYU Violet VIP" } } }
      ])
    end

    it "leaves the email blank so Stripe opens on its payment options instead of jumping into Link" do
      start

      expect(gateway.created.last).not_to have_key(:customer_email)
    end
  end

  describe "#finish" do
    def finish(session_id = "cs_test_paid", user: student)
      checkout.finish(session_id: session_id, user: user, ip_address: "127.0.0.1")
    end

    it "makes the student a VIP once Stripe says the payment went through" do
      gateway.add_session(id: "cs_test_paid", user: student)

      expect(finish).to be(true)
      expect(student.reload).to be_vip
    end

    it "does nothing while the payment is still unpaid" do
      gateway.add_session(id: "cs_test_paid", user: student, payment_status: "unpaid")

      expect(finish).to be(false)
      expect(student.reload).not_to be_vip
    end

    it "will not upgrade someone else with another student's payment" do
      other = User.create!(name: "Abhi Student", email: "as1000@nyu.edu", password: "password123")
      gateway.add_session(id: "cs_test_paid", user: other)

      expect(finish).to be(false)
      expect(student.reload).not_to be_vip
      expect(other.reload).not_to be_vip
    end

    it "ignores a checkout that Stripe does not know about" do
      expect(finish("cs_test_missing")).to be(false)
    end

    it "is false when card payments are not set up" do
      expect(described_class.new(gateway: nil).finish(session_id: "cs_test_paid", user: student, ip_address: "127.0.0.1")).to be(false)
    end
  end

  describe "#fulfill" do
    it "upgrades the student named on a paid VIP checkout" do
      session = FakeStripeGateway.session(id: "cs_test_paid", user: student)

      expect(checkout.fulfill(session, ip_address: "127.0.0.1")).to be(true)
      expect(student.reload).to be_vip
    end

    it "ignores paid checkouts for anything other than VIP" do
      session = FakeStripeGateway.session(id: "cs_test_other", user: student, purpose: "something_else")

      expect(checkout.fulfill(session, ip_address: "127.0.0.1")).to be(false)
      expect(student.reload).not_to be_vip
    end
  end
end
