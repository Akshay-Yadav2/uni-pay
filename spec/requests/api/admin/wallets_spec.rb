require "rails_helper"

RSpec.describe "Admin wallets API", type: :request do
  let(:tandon) { Tenant.create!(name: "NYU Tandon") }
  let(:stern) { Tenant.create!(name: "NYU Stern") }
  let(:admin) { User.create!(name: "Tandon Admin", email: "admin@nyu.edu", password: "password123", role: "admin", tenant: tandon) }
  let!(:ana_wallet) do
    User.create!(name: "Ana Lopez", email: "ana@nyu.edu", password: "password123", tenant: tandon)
        .create_wallet!(balance: 120)
  end
  let!(:ben_wallet) do
    User.create!(name: "Ben Carter", email: "ben@nyu.edu", password: "password123", tenant: stern)
        .create_wallet!(balance: 75)
  end

  def auth_headers(user)
    { "Authorization" => "Bearer #{ApiAccessToken.issue(user: user)}" }
  end

  def json_body
    response.parsed_body
  end

  describe "GET /api/v1/admin/wallets" do
    it "starts on the admin's own campus" do
      get "/api/v1/admin/wallets", headers: auth_headers(admin), as: :json

      expect(response).to have_http_status(:ok)
      expect(json_body["campus"]).to eq("NYU Tandon")
      emails = json_body["wallets"].map { |wallet| wallet["email"] }
      expect(emails).to include("ana@nyu.edu")
      expect(emails).not_to include("ben@nyu.edu")
      expect(json_body["wallets"].find { |wallet| wallet["email"] == "ana@nyu.edu" })
        .to include("id" => ana_wallet.id, "name" => "Ana Lopez", "balance" => 120)
    end

    it "lists every campus for an admin with no campus of their own" do
      lost_admin = User.create!(email: "lost-admin@nyu.edu", password: "password123", role: "admin")

      get "/api/v1/admin/wallets", headers: auth_headers(lost_admin), as: :json

      expect(response).to have_http_status(:ok)
      expect(json_body["campus"]).to be_nil
      expect(json_body["wallets"].map { |wallet| wallet["email"] }).to include("ana@nyu.edu", "ben@nyu.edu")
    end

    it "is forbidden for students" do
      get "/api/v1/admin/wallets", headers: auth_headers(ana_wallet.user), as: :json

      expect(response).to have_http_status(:forbidden)
      expect(json_body.dig("error", "code")).to eq("forbidden")
    end

    it "requires a token" do
      get "/api/v1/admin/wallets", as: :json
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "GET /api/v1/admin/wallets/:id" do
    it "shows a wallet from the admin's campus with its recent transactions" do
      ana_wallet.ledger_entries.create!(amount: 25, description: "Event: HackNYU check-in", entry_type: "event_credit")

      get "/api/v1/admin/wallets/#{ana_wallet.id}", headers: auth_headers(admin), as: :json

      expect(response).to have_http_status(:ok)
      expect(json_body["wallet"]).to include("email" => "ana@nyu.edu", "balance" => 120)
      expect(json_body.dig("wallet", "recent_transactions", 0, "title")).to eq("Event: HackNYU check-in")
    end

    it "returns 404 for a wallet that does not exist" do
      get "/api/v1/admin/wallets/0", headers: auth_headers(admin), as: :json

      expect(response).to have_http_status(:not_found)
    end

    it "is forbidden for students" do
      get "/api/v1/admin/wallets/#{ana_wallet.id}", headers: auth_headers(ana_wallet.user), as: :json
      expect(response).to have_http_status(:forbidden)
    end
  end
end
