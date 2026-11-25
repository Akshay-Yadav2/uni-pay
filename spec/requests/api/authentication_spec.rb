require "rails_helper"

RSpec.describe "API authentication", type: :request do
  let!(:campus) { Tenant.create!(name: "NYU Tandon") }
  let(:password) { "Password123!" }
  let(:user) do
    User.create!(name: "API Student", email: "student@nyu.edu", password: password, tenant: campus)
  end

  def bearer(token)
    { "Authorization" => "Bearer #{token}" }
  end

  describe "POST /api/v1/registrations" do
    let(:details) do
      { name: "New Student", email: "new.student@nyu.edu", password: password,
        password_confirmation: password, tenant_id: campus.id }
    end

    it "records the campus request without granting access or issuing a JWT" do
      expect {
        post "/api/v1/registrations", params: { user: details.merge(role: "admin", tier: "vip") }, as: :json
      }.to change(User, :count).by(1)

      expect(response).to have_http_status(:created)
      created = User.find_by!(email: details[:email])
      expect(created.tenant).to be_nil
      expect(created.requested_tenant).to eq(campus)
      expect(created.role).to eq("student")
      expect(created.tier).to eq("free")
      expect(response.parsed_body.fetch("status")).to eq("pending_campus_approval")
      expect(response.parsed_body).not_to have_key("token")
    end

    it "rejects a missing or unknown campus without creating an account" do
      [ nil, campus.id + 1000 ].each do |tenant_id|
        expect {
          post "/api/v1/registrations", params: { user: details.merge(tenant_id: tenant_id) }, as: :json
        }.not_to change(User, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.parsed_body.dig("error", "details")).to include("Campus must be selected")
      end
    end

    it "rejects a non-NYU email" do
      post "/api/v1/registrations", params: { user: details.merge(email: "student@gmail.com") }, as: :json

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body.dig("error", "code")).to eq("validation_failed")
    end
  end

  describe "POST /api/v1/session" do
    it "allows access to the approved campus after an administrator approves the request" do
      post "/api/v1/registrations", params: {
        user: { email: "pending@nyu.edu", password: password,
                password_confirmation: password, tenant_id: campus.id }
      }, as: :json
      student = User.find_by!(email: "pending@nyu.edu")
      admin = User.create!(email: "admin@nyu.edu", password: password, role: "admin", tenant: campus)
      item = MarketplaceItem.create!(name: "Tandon Hoodie", credit_cost: 50, tenant: campus)
      other_campus = Tenant.create!(name: "NYU Stern")
      MarketplaceItem.create!(name: "Stern Hoodie", credit_cost: 50, tenant: other_campus)

      post "/login", params: { email: admin.email, password: password }
      patch approve_campus_admin_user_path(student)
      expect(response).to redirect_to(admin_users_path)

      post "/api/v1/session", params: { email: student.email, password: password }, as: :json
      expect(response).to have_http_status(:ok)
      token = response.parsed_body.fetch("token")
      get "/api/v1/marketplace_items", headers: bearer(token)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.fetch("items").map { |entry| entry.fetch("id") }).to eq([ item.id ])
    end

    it "does not issue a JWT until the campus is approved" do
      post "/api/v1/registrations", params: {
        user: { email: "pending@nyu.edu", password: password,
                password_confirmation: password, tenant_id: campus.id }
      }, as: :json

      post "/api/v1/session", params: { email: "pending@nyu.edu", password: password }, as: :json

      expect(response).to have_http_status(:forbidden)
      expect(response.parsed_body.dig("error", "code")).to eq("campus_pending")
      expect(response.parsed_body).not_to have_key("token")
    end

    it "blocks a pending account even if it has a signed token" do
      pending_user = User.create!(email: "pending@nyu.edu", password: password, requested_tenant: campus)
      get "/api/v1/me", headers: bearer(ApiAccessToken.issue(user: pending_user))

      expect(response).to have_http_status(:forbidden)
      expect(response.parsed_body.dig("error", "code")).to eq("campus_pending")
    end

    it "returns a JWT that authorizes /me" do
      user
      post "/api/v1/session", params: { netid: "student", password: password }, as: :json

      expect(response).to have_http_status(:ok)
      token = response.parsed_body.fetch("token")
      expect(AuditLog.find_by!(event: "auth.login", user: user)).to be_present
      get "/api/v1/me", headers: bearer(token)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.dig("user", "id")).to eq(user.id)
    end

    it "rejects bad credentials using the shared error format" do
      user
      post "/api/v1/session", params: { netid: "student", password: "wrong" }, as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body.dig("error", "code")).to eq("invalid_credentials")
      expect(AuditLog.find_by!(event: "auth.login_failed", user: user)).to be_present
    end
  end

  describe "protected API requests" do
    it "rejects a request without a JWT, even when the HTML session is signed in" do
      user
      post "/login", params: { email: user.email, password: password }
      get "/api/v1/me"

      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body.dig("error", "code")).to eq("unauthorized")
    end

    it "rejects a forged JWT" do
      user
      forged = JWT.encode({ sub: user.id.to_s, exp: 1.hour.from_now.to_i }, "attacker-key", "HS256")
      get "/api/v1/me", headers: bearer(forged)

      expect(response).to have_http_status(:unauthorized)
    end

    it "rejects an expired JWT" do
      token = ApiAccessToken.issue(user: user)
      travel 2.hours do
        get "/api/v1/me", headers: bearer(token)
        expect(response).to have_http_status(:unauthorized)
      end
    end

    it "rejects the same JWT after logout" do
      token = ApiAccessToken.issue(user: user)
      delete "/api/v1/session", headers: bearer(token)

      expect(response).to have_http_status(:no_content)
      get "/api/v1/me", headers: bearer(token)
      expect(response).to have_http_status(:unauthorized)
    end
  end
end
