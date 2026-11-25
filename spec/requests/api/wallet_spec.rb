require "rails_helper"

RSpec.describe "Wallet API", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:student) do
    User.create!(name: "Hena Patel", email: "hena@nyu.edu", password: "password123", tier: "free", tenant: tenant)
  end

  def auth_headers(user)
    { "Authorization" => "Bearer #{ApiAccessToken.issue(user: user)}" }
  end

  def json_body
    response.parsed_body
  end

  describe "GET /api/v1/wallet" do
    it "rejects a request without a token" do
      get "/api/v1/wallet", as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(json_body.dig("error", "code")).to eq("unauthorized")
    end

    it "rejects a request with a bad token" do
      get "/api/v1/wallet", headers: { "Authorization" => "Bearer not-a-real-token" }, as: :json

      expect(response).to have_http_status(:unauthorized)
    end

    it "returns the balance, tier and daily allowance" do
      Wallet.create!(user: student, balance: 1250)

      get "/api/v1/wallet", headers: auth_headers(student), as: :json

      expect(response).to have_http_status(:ok)
      expect(json_body["wallet"]).to include(
        "balance" => 1250,
        "formatted_balance" => "1,250 credits",
        "tier" => "free",
        "tier_label" => "Free",
        "daily_limit" => 50,
        "remaining_daily_allowance" => 50,
        "daily_limit_reached" => false
      )
    end

    it "gives vip students the 500 credit limit" do
      student.update!(tier: "vip")
      Wallet.create!(user: student, balance: 900)

      get "/api/v1/wallet", headers: auth_headers(student), as: :json

      expect(json_body["wallet"]).to include("tier_label" => "VIP", "daily_limit" => 500)
    end

    it "creates an empty wallet the first time" do
      expect { get "/api/v1/wallet", headers: auth_headers(student), as: :json }.to change(Wallet, :count).by(1)

      expect(json_body["wallet"]).to include("balance" => 0, "recent_transactions" => [], "more_transactions" => false)
    end

    it "lists the 10 most recent transactions, newest first" do
      wallet = Wallet.create!(user: student, balance: 120)
      12.times do |i|
        wallet.ledger_entries.create!(amount: 10, description: "Check-in #{i}", entry_type: "event_credit",
                                      created_at: (12 - i).hours.ago)
      end

      get "/api/v1/wallet", headers: auth_headers(student), as: :json

      transactions = json_body.dig("wallet", "recent_transactions")
      expect(transactions.size).to eq(10)
      expect(transactions.first).to include("title" => "Check-in 11", "amount" => 10, "entry_type" => "event_credit")
      expect(json_body.dig("wallet", "more_transactions")).to be(true)
    end

    it "reports when today's transfer limit has been reached" do
      wallet = Wallet.create!(user: student, balance: 300)
      wallet.ledger_entries.create!(amount: -50, description: "PayDrop", entry_type: "transfer_out")

      get "/api/v1/wallet", headers: auth_headers(student), as: :json

      expect(json_body["wallet"]).to include("remaining_daily_allowance" => 0, "daily_limit_reached" => true)
    end
  end
end
