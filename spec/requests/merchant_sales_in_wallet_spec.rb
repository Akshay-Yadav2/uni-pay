require "rails_helper"

# A shop gets paid: when a student pays at the checkout terminal, the credits go into the
# wallet of the staff account that took the payment, and show in its transaction history.
# The terminal also lists today's payments.
RSpec.describe "Merchant sales in the merchant's wallet", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon", time_zone: "America/New_York") }
  let!(:merchant) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }
  let!(:cashier) do
    User.create!(name: "Casey Cashier", email: "casey@nyu.edu", password: "password123",
                 role: "merchant", tenant: tenant, merchant: merchant)
  end
  let!(:student) do
    User.create!(name: "Maya Student", email: "maya@nyu.edu", password: "password123", tenant: tenant)
        .tap { |user| user.create_wallet!(balance: 200) }
  end

  def sign_in(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  def pay_at_terminal(amount)
    token = RedemptionToken.issue(user: student, amount: amount)
    post merchant_checkout_path, params: { token_code: token.code }
  end

  it "adds the payment to the cashier's wallet and history" do
    sign_in(cashier)

    pay_at_terminal(20)

    payment = merchant.transactions.last
    expect(cashier.wallet.reload.balance).to eq(20)
    entry = cashier.wallet.ledger_entries.last
    expect(entry.entry_type).to eq("shop_sale")
    expect(entry.amount).to eq(20)
    expect(entry.description).to eq("Payment from Maya Student · #{payment.reference}")
    expect(student.wallet.reload.balance).to eq(180)
  end

  it "shows the payment under Received in the merchant's transaction history" do
    sign_in(cashier)
    pay_at_terminal(20)

    get wallet_transactions_path(filter: "received")

    expect(response.body).to include("Payment from Maya Student")
  end

  it "says who paid and how much right after the payment" do
    sign_in(cashier)

    pay_at_terminal(20)

    expect(flash[:notice]).to eq("Token successfully redeemed. 20 credits from Maya Student.")
  end

  it "lists today's payments on the terminal, newest first" do
    sign_in(cashier)
    travel_to(2.days.ago) { Transaction.redeem!(user: student, merchant: merchant, amount: 5) }
    pay_at_terminal(20)
    pay_at_terminal(30)

    get new_merchant_checkout_path

    rows = Nokogiri::HTML(response.body).css("section.todays-payments tbody tr").map { |row| row.text.squish }
    expect(rows.size).to eq(2)
    expect(rows.first).to include("Maya Student", "30 credits", merchant.transactions.order(:created_at).last.reference)
    expect(rows.last).to include("20 credits")
  end

  it "says so when there are no payments yet today" do
    sign_in(cashier)

    get new_merchant_checkout_path

    expect(response.body).to include("Today's payments", "No payments yet today.")
  end

  it "pays the shop's staff account when a student pays the shop directly" do
    sign_in(student)

    post merchant_redemption_path(merchant), params: { redemption: { amount: 15 } }

    expect(cashier.wallet.reload.balance).to eq(15)
    expect(cashier.wallet.ledger_entries.last.description).to start_with("Payment from Maya Student")
  end

  it "still takes the payment when the shop has no staff account" do
    cashier.update!(merchant: nil)

    payment = Transaction.redeem!(user: student, merchant: merchant, amount: 10)

    expect(payment).to be_persisted
    expect(student.wallet.reload.balance).to eq(190)
  end
end
