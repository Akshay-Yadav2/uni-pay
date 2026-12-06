require "rails_helper"

RSpec.describe "Admin wallets", type: :request do
  let(:tandon) { Tenant.create!(name: "NYU Tandon") }
  let(:stern) { Tenant.create!(name: "NYU Stern") }
  let!(:ana_wallet) do
    User.create!(name: "Ana Lopez", email: "ana@nyu.edu", password: "password123", tenant: tandon)
        .create_wallet!(balance: 120)
  end
  let!(:ben_wallet) do
    User.create!(name: "Ben Carter", email: "ben@nyu.edu", password: "password123", tenant: stern)
        .create_wallet!(balance: 75)
  end

  def sign_in_as(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  context "as an admin of a tenant" do
    let(:admin) { User.create!(email: "admin@nyu.edu", password: "password123", role: "admin", tenant: tandon) }

    before { sign_in_as(admin) }

    it "lists only the wallets in the admin's tenant" do
      get admin_wallets_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Ana Lopez", "120 credits")
      expect(response.body).not_to include("Ben Carter")
    end

    it "shows a wallet from the admin's tenant" do
      get admin_wallet_path(ana_wallet)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Ana Lopez", "120 credits")
    end

    it "lists the student's recent transactions" do
      ana_wallet.ledger_entries.create!(amount: 30, description: "Event: HackNYU check-in", entry_type: "event_credit")

      get admin_wallet_path(ana_wallet)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Event: HackNYU check-in")
    end

    it "treats a wallet from another tenant as not found" do
      get admin_wallet_path(ben_wallet)
      expect(response).to have_http_status(:not_found)
      expect(response.body).to include("Wallet not found.")
      expect(response.body).not_to include("75 credits")
    end
  end

  context "as an admin without a tenant" do
    it "shows no wallets at all" do
      sign_in_as(User.create!(email: "lost-admin@nyu.edu", password: "password123", role: "admin"))
      get admin_wallets_path
      expect(response.body).not_to include("Ana Lopez", "Ben Carter")
    end
  end

  context "as a student" do
    it "is redirected to their own wallet" do
      sign_in_as(ana_wallet.user)
      get admin_wallets_path
      expect(response).to redirect_to(wallet_path)
      expect(flash[:alert]).to eq("You are not authorized to view that page.")
    end
  end

  context "when not signed in" do
    it "is sent to the login page" do
      get admin_wallets_path
      expect(response).to redirect_to(login_path)
    end
  end
end
