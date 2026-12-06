require "rails_helper"
require Rails.root.join("spec/support/welcome_credits_helper")

# Every student gets 100 credits the first time they sign in, however they sign in.
RSpec.describe "Welcome credits on first login", type: :request do
  include WelcomeCreditsHelper

  around { |example| with_welcome_credits { example.run } }

  let!(:tandon) { Tenant.create!(name: "NYU Tandon") }
  let(:password) { "Password123!" }
  let!(:student) { User.create!(name: "Ana Lopez", email: "al1234@nyu.edu", password: password, tenant: tandon) }

  def balance_of(user)
    user.reload.wallet&.balance.to_i
  end

  def log_in
    post "/login", params: { email: student.email, password: password }
  end

  describe "logging in with a password" do
    it "gives 100 credits on the first login" do
      log_in

      expect(balance_of(student)).to eq(100)
    end

    it "does not give them again on later logins" do
      log_in
      delete "/logout"
      log_in

      expect(balance_of(student)).to eq(100)
    end

    it "gives nothing for a wrong password" do
      post "/login", params: { email: student.email, password: "wrong-password" }

      expect(balance_of(student)).to eq(0)
    end

    it "shows the bonus on the wallet history page" do
      log_in
      get "/wallet/transactions"

      expect(response.body).to include("Welcome bonus")
    end
  end

  describe "signing up" do
    it "waits for the campus to be approved before paying a new account" do
      post "/signup", params: { user: { name: "New Student", email: "ns1234@nyu.edu", password: password,
                                        password_confirmation: password, tenant_id: tandon.id } }

      expect(balance_of(User.find_by!(email: "ns1234@nyu.edu"))).to eq(0)
    end
  end

  describe "campus approval" do
    let!(:pending_student) do
      User.create!(name: "Pat Pending", email: "pp1234@nyu.edu", password: password, requested_tenant: tandon)
    end
    let!(:admin) do
      User.create!(name: "Ada Admin", email: "ada@nyu.edu", password: password, role: "admin", tenant: tandon)
    end

    it "pays nothing when a student logs in while their campus is pending" do
      post "/login", params: { email: pending_student.email, password: password }

      expect(balance_of(pending_student)).to eq(0)
    end

    it "pays 100 credits when an admin approves the campus" do
      post "/login", params: { email: admin.email, password: password }
      patch approve_campus_admin_user_path(pending_student)

      expect(balance_of(pending_student)).to eq(100)
      expect(pending_student.wallet.ledger_entries.where(entry_type: "welcome_bonus").count).to eq(1)
    end

    it "pays 100 credits when an admin approves the campus through the API" do
      post "/api/v1/session", params: { email: admin.email, password: password }, as: :json
      token = response.parsed_body.fetch("token")

      post "/api/v1/admin/users/#{pending_student.id}/approve_campus", headers: { "Authorization" => "Bearer #{token}" }

      expect(response).to have_http_status(:ok)
      expect(balance_of(pending_student)).to eq(100)
    end

    it "still pays only once when the student logs in after approval" do
      post "/login", params: { email: admin.email, password: password }
      patch approve_campus_admin_user_path(pending_student)
      delete "/logout"

      post "/login", params: { email: pending_student.email, password: password }

      expect(balance_of(pending_student)).to eq(100)
    end
  end

  describe "Google" do
    around do |example|
      OmniAuth.config.test_mode = true
      example.run
    ensure
      OmniAuth.config.mock_auth[:google_oauth2] = nil
      OmniAuth.config.test_mode = false
    end

    def google_returns(email)
      OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
        provider: "google_oauth2", uid: "google-#{email}", info: { email: email, name: "Google Student" },
        extra: { raw_info: { email: email, email_verified: true, hd: "nyu.edu" } }
      )
      post "/auth/google_oauth2"
      follow_redirect!
    end

    it "gives 100 credits on the first Google sign-in to an existing account" do
      google_returns(student.email)

      expect(balance_of(student)).to eq(100)
    end

    it "waits for the campus to be approved before paying an account created with Google" do
      google_returns("gs1234@nyu.edu")
      post google_signup_path, params: { tenant_id: tandon.id }

      expect(balance_of(User.find_by!(email: "gs1234@nyu.edu"))).to eq(0)
    end
  end

  describe "the API" do
    it "gives 100 credits on the first API login, once" do
      2.times { post "/api/v1/session", params: { email: student.email, password: password }, as: :json }

      expect(response).to have_http_status(:ok)
      expect(balance_of(student)).to eq(100)
    end

    it "gives 100 credits on the first OAuth token request" do
      post "/api/v1/oauth/token", params: { grant_type: "password", username: "al1234", password: password }

      expect(response).to have_http_status(:ok)
      expect(balance_of(student)).to eq(100)
    end
  end

  it "does not pay again to a student who already got the bonus some other way" do
    student.claim_welcome_credits!

    log_in

    expect(balance_of(student)).to eq(100)
  end
end
