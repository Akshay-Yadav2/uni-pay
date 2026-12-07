require "rails_helper"
require "support/fake_stripe_gateway"

RSpec.describe CardTopUp do
  let(:gateway) { FakeStripeGateway.new }
  let(:student) { User.create!(name: "Fiona Free", email: "ff1000@nyu.edu", password: "password123") }
  let(:top_up) { described_class.new(gateway: gateway) }

  it "gives 10 credits for every dollar" do
    expect(described_class.credits_for(10)).to eq(100)
  end

  it "offers $5, $10 and $20" do
    expect(described_class::PRESET_DOLLARS).to eq([ 5, 10, 20 ])
  end

  describe ".dollars_from" do
    it "reads whole dollars from $1 to $50" do
      expect(described_class.dollars_from("1")).to eq(1)
      expect(described_class.dollars_from(" 50 ")).to eq(50)
    end

    it "rejects anything else" do
      [ nil, "", "0", "51", "-5", "2.50", "ten" ].each do |input|
        expect(described_class.dollars_from(input)).to be_nil, "expected #{input.inspect} to be rejected"
      end
    end
  end

  describe "#available?" do
    it "is true when a Stripe gateway is set up" do
      expect(top_up).to be_available
    end

    it "is false without one" do
      expect(described_class.new(gateway: nil)).not_to be_available
    end
  end

  describe "#start" do
    def start(dollars = 10)
      top_up.start(user: student, dollars: dollars, success_url: "https://pay.test/success", cancel_url: "https://pay.test/add-money")
    end

    it "returns the Stripe Checkout page to send the student to" do
      expect(start).to eq(FakeStripeGateway::CHECKOUT_URL)
    end

    it "asks Stripe for a one-time payment for the credits, tied to the student" do
      start(10)

      params = gateway.created.last
      expect(params).to include(mode: "payment", client_reference_id: student.id.to_s,
                                success_url: "https://pay.test/success", cancel_url: "https://pay.test/add-money")
      expect(params[:metadata]).to eq(purpose: "credit_top_up", user_id: student.id.to_s, credits: "100")
      expect(params[:line_items]).to eq([
        { quantity: 1, price_data: { currency: "usd", unit_amount: 1000, product_data: { name: "NYU Pay credits (100)" } } }
      ])
    end

    it "leaves the email blank so Stripe opens on its payment options instead of jumping into Link" do
      start(10)

      expect(gateway.created.last).not_to have_key(:customer_email)
    end

    it "refuses an amount outside $1 to $50" do
      expect { start(51) }.to raise_error(ArgumentError)
      expect(gateway.created).to be_empty
    end
  end

  describe "#finish" do
    def finish(session_id = "cs_test_paid", user: student)
      top_up.finish(session_id: session_id, user: user)
    end

    it "adds the credits once Stripe says the payment went through" do
      gateway.add_top_up_session(id: "cs_test_paid", user: student, dollars: 10)

      expect(finish).to eq(100)
      expect(student.wallet!.reload.balance).to eq(100)
    end

    it "does nothing while the payment is still unpaid" do
      gateway.add_top_up_session(id: "cs_test_paid", user: student, dollars: 10, payment_status: "unpaid")

      expect(finish).to be_nil
      expect(student.wallet!.reload.balance).to eq(0)
    end

    it "will not add credits to someone else with another student's payment" do
      other = User.create!(name: "Abhi Student", email: "as1000@nyu.edu", password: "password123")
      gateway.add_top_up_session(id: "cs_test_paid", user: other, dollars: 10)

      expect(finish).to be_nil
      expect(student.wallet!.reload.balance).to eq(0)
      expect(other.wallet!.reload.balance).to eq(0)
    end

    it "ignores a checkout that Stripe does not know about" do
      expect(finish("cs_test_missing")).to be_nil
    end

    it "is nil when card payments are not set up" do
      expect(described_class.new(gateway: nil).finish(session_id: "cs_test_paid", user: student)).to be_nil
    end
  end

  describe "#fulfill" do
    let(:session) { FakeStripeGateway.top_up_session(id: "cs_test_paid", user: student, dollars: 20) }

    it "credits the wallet with what the student paid for" do
      expect(top_up.fulfill(session)).to eq(200)

      wallet = student.wallet!.reload
      expect(wallet.balance).to eq(200)
      expect(wallet.ledger_entries.last).to have_attributes(amount: 200, entry_type: "card_top_up",
                                                           description: "Added money by card ($20)",
                                                           stripe_session_id: "cs_test_paid")
    end

    it "only adds the credits once for the same payment" do
      top_up.fulfill(session)

      expect(top_up.fulfill(session)).to eq(200)
      expect(student.wallet!.reload.balance).to eq(200)
      expect(student.wallet!.ledger_entries.count).to eq(1)
    end

    it "writes the top-up to the audit log" do
      top_up.fulfill(session)

      audit = AuditLog.for_event("wallet.card_top_up").last
      expect(audit.user).to eq(student)
      expect(audit.audited_changes).to include("credits" => 200, "amount_cents" => 2000, "stripe_session" => "cs_test_paid")
    end

    it "ignores paid checkouts for anything other than adding money" do
      vip = FakeStripeGateway.session(id: "cs_test_vip", user: student)

      expect(top_up.fulfill(vip)).to be_nil
      expect(student.wallet!.reload.balance).to eq(0)
    end
  end
end
