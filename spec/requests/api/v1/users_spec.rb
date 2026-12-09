# frozen_string_literal: true

require "openapi_helper"

RSpec.describe "Users API", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let!(:student) do
    User.create!(name: "Fiona Free", email: "ff1000@nyu.edu", password: "password123", tenant: tenant)
      .tap { |user| user.create_wallet!(balance: 300) }
  end

  # The API uses JWT bearer tokens (#125): sign in through the API and send the token back.
  def sign_in(netid = "ff1000")
    post "/api/v1/session", params: { netid: netid, password: "password123" }
    @api_token = response.parsed_body.fetch("token")
  end

  def auth_headers
    @api_token ? { "Authorization" => "Bearer #{@api_token}" } : {}
  end

  let(:Authorization) { @api_token ? "Bearer #{@api_token}" : "Bearer not-signed-in" }

  def upgrade(id = student.id, tier: "vip")
    patch "/api/v1/users/#{id}", params: { user: { tier: tier } }, headers: auth_headers
  end

  def error_code
    JSON.parse(response.body).dig("error", "code")
  end

  path "/api/v1/users/{id}" do
    patch "Upgrade the signed-in student to NYU Violet VIP for 200 credits" do
      tags "Users"
      consumes "application/json"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      parameter name: :Authorization, in: :header, required: false, schema: { type: :string },
                description: "Bearer token from POST /api/v1/session"
      description "Pays 200 credits from the wallet and switches the tier to vip. Only {\"user\": {\"tier\": \"vip\"}} on your own id is accepted. VIP is a student plan: merchants, moderators and admins get 403."
      parameter name: :id, in: :path, type: :integer, required: true
      parameter name: :body, in: :body, required: true, schema: {
        type: :object, required: %w[user],
        properties: { user: { type: :object, required: %w[tier], properties: { tier: { type: :string, enum: %w[vip] } } } }
      }
      let(:id) { student.id }
      let(:body) { { user: { tier: "vip" } } }

      response "200", "upgraded to VIP" do
        before { sign_in }
        schema type: :object, required: %w[user wallet], properties: {
          user: { "$ref" => "#/components/schemas/User" },
          wallet: { "$ref" => "#/components/schemas/Wallet" }
        }
        run_test!
      end

      response "401", "not signed in" do
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "403", "changing another student's tier, or a merchant, moderator or admin account" do
        let(:id) { User.create!(email: "as23662@nyu.edu", password: "password123", tenant: tenant).id }
        before { sign_in }
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "404", "user not found" do
        let(:id) { 999_999 }
        before { sign_in }
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "422", "not enough credits, already VIP, or an unsupported tier" do
        before do
          student.wallet.update!(balance: 150)
          sign_in
        end
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end
  end

  describe "PATCH /api/v1/users/:id (upgrade to VIP)" do
    it "upgrades the student, takes 200 credits and returns 200 with the user and wallet" do
      sign_in
      upgrade

      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)
      expect(body["user"]).to include("tier" => "vip", "plan_name" => "NYU Violet VIP")
      expect(body["wallet"]["balance"]).to eq(100)
    end

    it "returns 401 when nobody is signed in" do
      upgrade

      expect(response).to have_http_status(:unauthorized)
    end

    it "returns 403 when changing another student's tier" do
      other = User.create!(email: "as23662@nyu.edu", password: "password123", tenant: tenant)
      sign_in

      upgrade(other.id)

      expect(response).to have_http_status(:forbidden)
      expect(other.reload.tier).to eq("free")
    end

    it "returns 404 when the user does not exist" do
      sign_in

      upgrade(999_999)

      expect(response).to have_http_status(:not_found)
    end

    it "returns 422 when the balance is too low and keeps the student on Free" do
      student.wallet.update!(balance: 150)
      sign_in

      upgrade

      expect(response).to have_http_status(:unprocessable_entity)
      expect(error_code).to eq("insufficient_credits")
      expect(student.reload.tier).to eq("free")
      expect(student.wallet.reload.balance).to eq(150)
    end

    it "returns 422 when the student is already VIP and charges nothing" do
      student.update!(tier: "vip")
      sign_in

      upgrade

      expect(response).to have_http_status(:unprocessable_entity)
      expect(error_code).to eq("already_vip")
      expect(student.wallet.reload.balance).to eq(300)
    end

    it "returns 422 for any tier change other than upgrading to VIP" do
      sign_in

      upgrade(tier: "admin")

      expect(response).to have_http_status(:unprocessable_entity)
      expect(error_code).to eq("validation_failed")
    end
  end
end
