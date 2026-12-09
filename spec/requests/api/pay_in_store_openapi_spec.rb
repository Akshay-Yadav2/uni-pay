# frozen_string_literal: true

require "openapi_helper"

# The API version of Pay in store: a student makes a one-time code to show at a campus shop,
# and the shop enters it with POST /api/v1/merchant_checkouts.
RSpec.describe "Pay in store API", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let!(:student) do
    User.create!(name: "Maya Student", email: "maya@nyu.edu", password: "password123", tenant: tenant)
        .tap { |user| user.create_wallet!(balance: 100) }
  end
  let(:Authorization) { "Bearer #{ApiAccessToken.issue(user: student)}" }

  path "/api/v1/pay_in_store_codes" do
    post "Make a one-time code to pay at a campus shop" do
      tags "Pay in store"
      consumes "application/json"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Makes an 8-character code worth the given credits, valid for 10 minutes and only once. " \
                  "The shop enters it at POST /api/v1/merchant_checkouts. Making a new code cancels the student's " \
                  "older unused one."
      parameter name: :body, in: :body, required: true, schema: {
        type: :object, required: %w[amount],
        properties: { amount: { type: :integer, example: 20, description: "Credits to pay" } }
      }
      let(:body) { { amount: 20 } }

      response "201", "code made" do
        schema type: :object, required: %w[pay_in_store_code], properties: {
          pay_in_store_code: {
            type: :object, required: %w[code amount expires_at],
            properties: {
              code: { type: :string, example: "K7Q2M9XA" },
              amount: { type: :integer, example: 20 },
              expires_at: { type: :string, format: "date-time" }
            }
          }
        }

        run_test! do
          code = response.parsed_body.fetch("pay_in_store_code")
          expect(code["code"]).to match(/\A[A-HJ-NP-Z2-9]{8}\z/)
          expect(code["amount"]).to eq(20)
        end
      end

      response "422", "more credits than the student has, or not a positive whole number" do
        let(:body) { { amount: 500 } }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! do
          expect(response.parsed_body.dig("error", "message")).to eq("You only have 100 credits")
        end
      end

      response "403", "moderators and admins don't spend credits" do
        let(:Authorization) do
          moderator = User.create!(name: "Mo Moderator", email: "mo@nyu.edu", password: "password123",
                                   role: "moderator", tenant: tenant)
          "Bearer #{ApiAccessToken.issue(user: moderator)}"
        end

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! { expect(response.parsed_body.dig("error", "code")).to eq("no_credits") }
      end

      response "401", "missing or invalid token" do
        let(:Authorization) { "Bearer not-a-token" }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end
  end

  describe "entering the code at the shop" do
    let!(:merchant) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }
    let!(:cashier) do
      User.create!(name: "Casey Cashier", email: "casey@nyu.edu", password: "password123",
                   role: "merchant", tenant: tenant, merchant: merchant)
    end

    it "names expired and replaced codes for API clients" do
      old = RedemptionToken.issue(user: student, amount: 20)
      RedemptionToken.issue(user: student, amount: 30)
      headers = { "Authorization" => "Bearer #{ApiAccessToken.issue(user: cashier)}" }

      post "/api/v1/merchant_checkouts", params: { token_code: old.code }, headers: headers
      expect(response.parsed_body.dig("error", "code")).to eq("token_cancelled")

      travel 11.minutes do
        post "/api/v1/merchant_checkouts", params: { token_code: student.redemption_tokens.last.code }, headers: headers
        expect(response.parsed_body.dig("error", "code")).to eq("token_expired")
      end
    end
  end
end
