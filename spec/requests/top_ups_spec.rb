require "rails_helper"
require "support/fake_stripe_gateway"

RSpec.describe "Add money", type: :request do
  let(:tandon) { Tenant.create!(name: "NYU Tandon") }
  let(:student) { User.create!(name: "Fiona Free", email: "ff1000@nyu.edu", password: "password123", tenant: tandon) }
  let(:gateway) { FakeStripeGateway.new }

  before { VipCardCheckout.gateway = gateway }
  after { VipCardCheckout.gateway = nil }

  def sign_in(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  context "when not signed in" do
    it "sends the visitor to the sign in page" do
      get new_wallet_top_up_path

      expect(response).to redirect_to(login_path)
    end
  end

  it "keeps students waiting for campus approval out" do
    pending_student = User.create!(name: "Pat Pending", email: "pp1000@nyu.edu", password: "password123", requested_tenant: tandon)
    sign_in(pending_student)

    get new_wallet_top_up_path

    expect(response).to redirect_to(dashboard_path)
  end

  describe "the Add money page" do
    before { sign_in(student) }

    it "shows the balance, the three amounts, a custom amount and the rate" do
      Wallet.create!(user: student, balance: 85)

      get new_wallet_top_up_path

      expect(response.body).to include("Add money", "85 credits", "Other", "$1 = 10 credits", "Continue to payment")
      expect(response.body).to include("$5", "50 credits", "$10", "100 credits", "$20", "200 credits")
      expect(response.body).to include("can't be cashed out")
    end

    it "picks $10 to start with" do
      get new_wallet_top_up_path

      expect(response.body).to match(/<input[^>]*value="10"[^>]*checked/)
    end

    it "tells a student who backed out of Stripe that they were not charged" do
      get new_wallet_top_up_path(checkout: "canceled")

      expect(response.body).to include("Payment canceled. You weren&#39;t charged.")
    end
  end

  describe "continuing to payment" do
    before { sign_in(student) }

    it "sends the student to Stripe Checkout for the amount they picked" do
      post wallet_top_up_path, params: { dollars: "20" }

      expect(response).to have_http_status(:see_other)
      expect(response).to redirect_to(FakeStripeGateway::CHECKOUT_URL)
      expect(gateway.created.last[:line_items].first[:price_data][:unit_amount]).to eq(2000)
      expect(gateway.created.last[:success_url]).to eq("#{success_wallet_top_up_url}?session_id={CHECKOUT_SESSION_ID}")
      expect(gateway.created.last[:cancel_url]).to eq(new_wallet_top_up_url(checkout: "canceled"))
    end

    it "uses the custom amount when one is typed in" do
      post wallet_top_up_path, params: { dollars: "other", custom_dollars: "7" }

      expect(gateway.created.last[:line_items].first[:price_data][:unit_amount]).to eq(700)
    end

    it "asks again when the custom amount is missing or out of range" do
      [ { dollars: "other", custom_dollars: "" }, { dollars: "other", custom_dollars: "75" }, {} ].each do |params|
        post wallet_top_up_path, params: params

        expect(response).to redirect_to(new_wallet_top_up_path)
        expect(flash[:alert]).to eq("Enter a whole-dollar amount from $1 to $50.")
      end
      expect(gateway.created).to be_empty
    end

    it "says so when card payments are not set up" do
      VipCardCheckout.gateway = nil
      allow(StripeGateway).to receive(:default).and_return(nil)

      post wallet_top_up_path, params: { dollars: "10" }

      expect(response).to redirect_to(new_wallet_top_up_path)
      expect(flash[:alert]).to eq("Card payments aren't set up yet.")
    end

    it "says so when Stripe cannot be reached" do
      allow(gateway).to receive(:create_checkout_session).and_raise(Stripe::APIConnectionError.new("down"))

      post wallet_top_up_path, params: { dollars: "10" }

      expect(response).to redirect_to(new_wallet_top_up_path)
      expect(flash[:alert]).to eq("We couldn't reach Stripe. Please try again.")
    end
  end

  describe "coming back from Stripe" do
    before { sign_in(student) }

    it "adds the credits and shows them in the wallet" do
      gateway.add_top_up_session(id: "cs_test_paid", user: student, dollars: 10)

      get success_wallet_top_up_path(session_id: "cs_test_paid")
      follow_redirect!

      expect(response.body).to include("Added 100 credits to your wallet.", "Added money by card ($10)", "+100")
      expect(student.wallet!.reload.balance).to eq(100)
    end

    it "does not add the credits twice when the page is reloaded" do
      gateway.add_top_up_session(id: "cs_test_paid", user: student, dollars: 10)

      2.times { get success_wallet_top_up_path(session_id: "cs_test_paid") }

      expect(student.wallet!.reload.balance).to eq(100)
    end

    it "says so when the payment cannot be confirmed" do
      get success_wallet_top_up_path(session_id: "cs_test_missing")

      expect(response).to redirect_to(wallet_path)
      expect(flash[:alert]).to eq("We couldn't confirm your card payment.")
      expect(student.wallet!.reload.balance).to eq(0)
    end
  end

  describe "the wallet page" do
    it "links to Add money next to Send credits" do
      sign_in(student)

      get wallet_path

      expect(response.body).to include(%(href="#{new_wallet_top_up_path}">Add money</a>))
    end
  end
end
