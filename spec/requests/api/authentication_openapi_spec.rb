require "openapi_helper"

RSpec.describe "API authentication documentation", type: :request do
  path "/api/v1/registrations" do
    post "Register a student" do
      tags "Authentication"
      description "Creates an account with a campus request. An administrator must approve the campus before login."
      consumes "application/json"
      produces "application/json"
      parameter name: :registration, in: :body, required: true, schema: {
        type: :object,
        required: %w[user],
        properties: {
          user: {
            type: :object,
            required: %w[email password password_confirmation tenant_id],
            properties: {
              name: { type: :string, example: "New Student" },
              email: { type: :string, format: :email, example: "student@nyu.edu" },
              password: { type: :string, format: :password },
              password_confirmation: { type: :string, format: :password },
              tenant_id: { type: :integer, example: 1, description: "Campus requested for administrator approval" }
            }
          }
        }
      }

      response "201", "account created; campus approval pending" do
        let(:campus) { Tenant.create!(name: "NYU Tandon") }
        let(:registration) do
          { user: { email: "new@nyu.edu", password: "Password123!",
                    password_confirmation: "Password123!", tenant_id: campus.id } }
        end
        schema "$ref" => "#/components/schemas/RegistrationResponse"
        run_test!
      end

      response "422", "registration rejected" do
        let(:registration) do
          { user: { email: "new@nyu.edu", password: "Password123!",
                    password_confirmation: "Password123!", tenant_id: 999_999 } }
        end
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end
  end

  path "/api/v1/me" do
    get "Get the signed-in user" do
      tags "Authentication"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Alias of GET /api/v1/session for mobile clients: the user the Bearer token belongs to."

      response "200", "signed in" do
        let(:user) { User.create!(email: "me@nyu.edu", password: "Password123!") }
        let(:Authorization) { "Bearer #{ApiAccessToken.issue(user: user)}" }
        schema type: :object, required: %w[user], properties: {
          user: { "$ref" => "#/components/schemas/User" }
        }
        run_test!
      end

      response "401", "not signed in" do
        let(:Authorization) { nil }
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end
  end
end
