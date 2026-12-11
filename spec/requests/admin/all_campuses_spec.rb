require "rails_helper"

# Admins run every campus: they start on their own campus and can switch to
# any other one, or to all campuses at once, on the users and wallets pages.
RSpec.describe "Admins across campuses", type: :request do
  let!(:tandon) { Tenant.create!(name: "NYU Tandon") }
  let!(:stern) { Tenant.create!(name: "NYU Stern") }
  let(:admin) { User.create!(name: "Ada Admin", email: "admin@nyu.edu", password: "password123", role: "admin", tenant: tandon) }
  let!(:ana) { User.create!(name: "Ana Lopez", email: "ana@nyu.edu", password: "password123", tenant: tandon) }
  let!(:ben) { User.create!(name: "Ben Carter", email: "ben@nyu.edu", password: "password123", tenant: stern) }
  let!(:ana_wallet) { ana.wallet || ana.create_wallet!(balance: 120) }
  let!(:ben_wallet) { ben.wallet || ben.create_wallet!(balance: 75) }

  def sign_in_as(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  before { sign_in_as(admin) }

  describe "GET /admin/users" do
    it "offers a campus picker with every campus" do
      get admin_users_path

      expect(response.body).to include("All campuses", "NYU Tandon", "NYU Stern")
    end

    it "shows another campus's users when that campus is picked" do
      get admin_users_path(campus: stern.id)

      expect(response.body).to include("Ben Carter")
      expect(response.body).not_to include("Ana Lopez")
    end

    it "shows everyone, with their campus, for all campuses" do
      get admin_users_path(campus: "all")

      expect(response.body).to include("Ana Lopez", "Ben Carter", "NYU Stern")
    end

    it "points to campus requests waiting on other campuses" do
      User.create!(name: "Pat Pending", email: "pat@nyu.edu", password: "password123", requested_tenant: stern)

      get admin_users_path

      expect(response.body).not_to include("Pat Pending")
      expect(response.body).to include("1 more request on other campuses")
    end
  end

  it "approves a campus request for another campus" do
    pat = User.create!(email: "pat@nyu.edu", password: "password123", requested_tenant: stern)

    patch approve_campus_admin_user_path(pat)

    expect(response).to redirect_to(admin_users_path)
    expect(pat.reload.tenant).to eq(stern)
  end

  it "changes the role of a user on another campus" do
    patch admin_user_path(ben), params: { user: { role: "moderator" } }

    expect(response).to redirect_to(admin_users_path)
    expect(ben.reload.role).to eq("moderator")
  end

  describe "GET /admin/wallets" do
    it "lists another campus's wallets when picked" do
      get admin_wallets_path(campus: stern.id)

      expect(response.body).to include("Ben Carter", "75 credits")
      expect(response.body).not_to include("Ana Lopez")
    end

    it "lists every wallet for all campuses" do
      get admin_wallets_path(campus: "all")

      expect(response.body).to include("Ana Lopez", "Ben Carter")
    end

    it "opens a wallet from another campus" do
      get admin_wallet_path(ben_wallet)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Ben Carter", "75 credits")
    end
  end

  it "still keeps moderators out of the users page" do
    moderator = User.create!(email: "mod@nyu.edu", password: "password123", role: "moderator", tenant: tandon)
    sign_in_as(moderator)

    get admin_users_path(campus: "all")

    expect(response).to redirect_to(root_path)
  end
end
