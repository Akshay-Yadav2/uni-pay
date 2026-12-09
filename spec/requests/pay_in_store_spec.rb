require "rails_helper"

# Pay in store: a student makes a one-time code for an amount and shows it (or its QR code)
# at a campus shop. The shop types or scans it on the checkout terminal to take the payment.
RSpec.describe "Pay in store", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:student) do
    User.create!(name: "Maya Student", email: "maya@nyu.edu", password: "password123", tenant: tenant)
        .tap { |user| user.create_wallet!(balance: 100) }
  end
  let(:merchant) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }

  def sign_in(user = student)
    post login_path, params: { email: user.email, password: "password123" }
  end

  it "sends guests to sign in" do
    get pay_in_store_path

    expect(response).to redirect_to(login_path)
  end

  it "is linked from the dashboard" do
    sign_in
    get dashboard_path

    expect(response.body).to include(%(href="#{pay_in_store_path}"))
  end

  it "asks how many credits to pay" do
    sign_in
    get pay_in_store_path

    expect(response.body).to include("Pay in store", "Get a code")
  end

  it "shows the code, its QR code and how long it lasts" do
    sign_in

    post pay_in_store_path, params: { amount: 20 }
    follow_redirect!

    token = student.redemption_tokens.last
    expect(response.body).to include(token.code, "20 credits", "Show this to the cashier")
    expect(response.parsed_body.css("img.pay-in-store-qr")).to be_present
  end

  it "refuses more credits than the student has" do
    sign_in

    post pay_in_store_path, params: { amount: 500 }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("You only have 100 credits")
    expect(student.redemption_tokens).to be_empty
  end

  it "lets the student cancel the code" do
    sign_in
    post pay_in_store_path, params: { amount: 20 }

    delete pay_in_store_path

    expect(student.redemption_tokens.last.status).to eq("cancelled")
    follow_redirect!
    expect(response.body).to include("Get a code")
  end

  it "tells the student once the shop has taken the payment" do
    sign_in
    post pay_in_store_path, params: { amount: 20 }
    TokenCheckout.new(merchant: merchant, code: student.redemption_tokens.last.code).call

    get pay_in_store_path

    expect(response.body).to include("Paid 20 credits to Tandon Cafe")
    expect(student.wallet.reload.balance).to eq(80)
  end

  it "says when the last code ran out" do
    sign_in
    post pay_in_store_path, params: { amount: 20 }

    travel 11.minutes do
      get pay_in_store_path

      expect(response.body).to include("Your last code expired", "Get a code")
    end
  end
end
