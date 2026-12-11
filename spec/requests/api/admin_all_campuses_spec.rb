require "rails_helper"

RSpec.describe "Admin API across campuses", type: :request do
  let!(:tandon) { Tenant.create!(name: "NYU Tandon") }
  let!(:stern) { Tenant.create!(name: "NYU Stern") }
  let(:admin) { User.create!(email: "admin@nyu.edu", password: "password123", role: "admin", tenant: tandon) }
  let!(:ana) { User.create!(name: "Ana Lopez", email: "ana@nyu.edu", password: "password123", tenant: tandon) }
  let!(:ben) { User.create!(name: "Ben Carter", email: "ben@nyu.edu", password: "password123", tenant: stern) }
  let!(:ana_wallet) { ana.wallet || ana.create_wallet!(balance: 120) }
  let!(:ben_wallet) { ben.wallet || ben.create_wallet!(balance: 75) }
  let(:headers) { { "Authorization" => "Bearer #{ApiAccessToken.issue(user: admin)}" } }

  def emails(key)
    response.parsed_body[key].map { |row| row["email"] }
  end

  it "lists another campus's users with ?campus=<id>" do
    get "/api/v1/admin/users", params: { campus: stern.id }, headers: headers

    expect(response.parsed_body["campus"]).to eq("NYU Stern")
    expect(emails("users")).to eq([ "ben@nyu.edu" ])
  end

  it "lists users from every campus with ?campus=all" do
    get "/api/v1/admin/users", params: { campus: "all" }, headers: headers

    expect(response.parsed_body["campus"]).to be_nil
    expect(emails("users")).to include("ana@nyu.edu", "ben@nyu.edu")
  end

  it "changes a user on another campus" do
    patch "/api/v1/admin/users/#{ben.id}", params: { user: { role: "moderator" } }, headers: headers, as: :json

    expect(response).to have_http_status(:ok)
    expect(ben.reload.role).to eq("moderator")
  end

  it "approves a request for another campus" do
    pat = User.create!(email: "pat@nyu.edu", password: "password123", requested_tenant: stern)

    post "/api/v1/admin/users/#{pat.id}/approve_campus", headers: headers

    expect(response).to have_http_status(:ok)
    expect(pat.reload.tenant).to eq(stern)
  end

  it "lists wallets from every campus with ?campus=all" do
    get "/api/v1/admin/wallets", params: { campus: "all" }, headers: headers

    expect(emails("wallets")).to include("ana@nyu.edu", "ben@nyu.edu")
  end

  it "shows a wallet from another campus" do
    get "/api/v1/admin/wallets/#{ben_wallet.id}", headers: headers

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.dig("wallet", "email")).to eq("ben@nyu.edu")
  end
end
