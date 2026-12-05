require "rails_helper"
require "support/fake_stripe_gateway"

RSpec.describe "Membership", type: :request do
  let(:student) { User.create!(name: "Fiona Free", email: "ff1000@nyu.edu", password: "password123") }

  def sign_in(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  context "when not signed in" do
    it "sends the visitor to the sign in page" do
      get membership_path

      expect(response).to redirect_to(login_path)
      expect(flash[:alert]).to eq("Please sign in to manage your membership.")
    end
  end

  describe "the membership page" do
    it "shows a Free student their plan, the VIP benefits and both ways to pay" do
      sign_in(student)

      get membership_path

      expect(response.body).to include("Your plan: Free", "500 credits a day", "No platform fee", "200 credits")
      expect(response.body).to include("Pay $1.99 with card", "Less than a subway ride", "Pay 200 credits")
    end

    it "shows a VIP their plan and no upgrade button" do
      student.update!(tier: "vip")
      sign_in(student)

      get membership_path

      expect(response.body).to include("Your plan: NYU Violet VIP")
      expect(response.body).not_to include("Pay $1.99 with card", "Pay 200 credits")
    end

    it "tells a student who backed out of Stripe that they were not charged" do
      sign_in(student)

      get membership_path(checkout: "canceled")

      expect(response.body).to include("Payment canceled. You weren&#39;t charged.")
    end
  end

  describe "upgrading" do
    it "upgrades a Free student with enough credits and welcomes them" do
      Wallet.create!(user: student, balance: 300)
      sign_in(student)

      post upgrade_membership_path
      follow_redirect!

      expect(response.body).to include("Welcome to NYU Violet VIP")
      expect(student.reload).to be_vip
    end

    it "tells a student without enough credits how many they need" do
      Wallet.create!(user: student, balance: 150)
      sign_in(student)

      post upgrade_membership_path
      follow_redirect!

      expect(response.body).to include("You need 200 credits to upgrade to VIP")
      expect(student.reload).not_to be_vip
    end

    it "does not let a visitor who is not signed in upgrade" do
      post upgrade_membership_path

      expect(response).to redirect_to(login_path)
    end
  end

  describe "paying by card" do
    let(:gateway) { FakeStripeGateway.new }

    before { VipCardCheckout.gateway = gateway }
    after { VipCardCheckout.gateway = nil }

    it "sends the student to Stripe Checkout" do
      sign_in(student)

      post checkout_membership_path

      expect(response).to redirect_to(FakeStripeGateway::CHECKOUT_URL)
      expect(gateway.created.last).to include(
        success_url: "http://www.example.com/membership/checkout/success?session_id={CHECKOUT_SESSION_ID}",
        cancel_url: "http://www.example.com/membership?checkout=canceled"
      )
    end

    it "welcomes the student back as a VIP once Stripe confirms the payment" do
      gateway.add_session(id: "cs_test_paid", user: student)
      sign_in(student)

      get checkout_success_membership_path(session_id: "cs_test_paid")
      follow_redirect!

      expect(response.body).to include("Welcome to NYU Violet VIP")
      expect(student.reload).to be_vip
    end

    it "keeps the student on Free when the payment cannot be confirmed" do
      gateway.add_session(id: "cs_test_paid", user: student, payment_status: "unpaid")
      sign_in(student)

      get checkout_success_membership_path(session_id: "cs_test_paid")
      follow_redirect!

      expect(response.body).to include("We couldn&#39;t confirm your card payment.")
      expect(student.reload).not_to be_vip
    end

    it "explains when Stripe cannot be reached" do
      allow(gateway).to receive(:create_checkout_session).and_raise(Stripe::APIConnectionError.new("timeout"))
      sign_in(student)

      post checkout_membership_path
      follow_redirect!

      expect(response.body).to include("We couldn&#39;t reach Stripe. Please try again.")
    end

    it "does not send a VIP to Stripe again" do
      student.update!(tier: "vip")
      sign_in(student)

      post checkout_membership_path

      expect(response).to redirect_to(membership_path)
      expect(gateway.created).to be_empty
    end

    it "says so when card payments are not set up" do
      VipCardCheckout.gateway = nil
      allow(StripeGateway).to receive(:default).and_return(nil)
      sign_in(student)

      post checkout_membership_path
      follow_redirect!

      expect(response.body).to include("Card payments aren&#39;t set up yet.")
    end

    it "does not let a visitor who is not signed in start a payment" do
      post checkout_membership_path

      expect(response).to redirect_to(login_path)
      expect(gateway.created).to be_empty
    end
  end
end
