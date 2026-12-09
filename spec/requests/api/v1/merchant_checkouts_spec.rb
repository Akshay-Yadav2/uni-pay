# frozen_string_literal: true

require "openapi_helper"

RSpec.describe "Merchant checkouts API", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let!(:merchant) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }
  let!(:cashier) do
    User.create!(name: "Casey Cashier", email: "casey@nyu.edu", password: "password123",
                 role: "merchant", tenant: tenant, merchant: merchant)
  end
  let!(:student) do
    User.create!(name: "Maya Student", email: "maya@nyu.edu", password: "password123", tenant: tenant)
  end
  let!(:wallet) { Wallet.create!(user: student, balance: 200) }
  let!(:redemption_token) { RedemptionToken.create!(user: student, code: "VALID123", amount: 50) }

  # The API uses JWT bearer tokens: sign in through the API and send the token back.
  def sign_in(netid = "casey")
    post "/api/v1/session", params: { netid: netid, password: "password123" }
    @api_token = response.parsed_body.fetch("token")
  end

  def auth_headers
    @api_token ? { "Authorization" => "Bearer #{@api_token}" } : {}
  end

  let(:Authorization) { @api_token ? "Bearer #{@api_token}" : "Bearer not-signed-in" }

  def scan(code)
    post "/api/v1/merchant_checkouts", params: { token_code: code }, headers: auth_headers
  end

  def error_code
    JSON.parse(response.body).dig("error", "code")
  end

  path "/api/v1/merchant_checkouts" do
    post "Redeem a student's token at the merchant checkout" do
      tags "Merchant"
      description "A merchant staff member submits the code scanned from a student's redemption token. " \
                  "The student is charged, the token is spent and the shop is paid in one step: the credits go " \
                  "into the wallet of the staff member who took the payment (a shop_sale entry)."
      consumes "application/json"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      parameter name: :Authorization, in: :header, required: false, schema: { type: :string },
                description: "Bearer token from POST /api/v1/session"
      parameter name: :body, in: :body, required: true, schema: {
        type: :object,
        required: %w[token_code],
        properties: {
          token_code: { type: :string, example: "VALID123", description: "Letters and digits only" }
        }
      }
      let(:body) { { token_code: "VALID123" } }

      response "201", "token redeemed" do
        before { sign_in }

        schema type: :object, required: %w[checkout], properties: {
          checkout: {
            type: :object,
            required: %w[message reference amount status merchant redeemed_at],
            properties: {
              message: { type: :string, example: "Token successfully redeemed." },
              reference: { type: :string, example: "NYU-AB12CD34EF" },
              amount: { type: :integer, example: 50 },
              status: { type: :string, example: "completed" },
              merchant: { type: :string, example: "Tandon Cafe" },
              redeemed_at: { type: :string, format: :date_time }
            }
          }
        }

        run_test! do |response|
          checkout = JSON.parse(response.body).fetch("checkout")
          expect(checkout).to include("message" => "Token successfully redeemed.", "amount" => 50,
                                      "status" => "completed", "merchant" => "Tandon Cafe")
          expect(checkout["reference"]).to be_present
          expect(wallet.reload.balance).to eq(150)
          expect(redemption_token.reload).to be_redeemed
        end
      end

      response "401", "not signed in" do
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "403", "the signed-in user is not merchant staff" do
        before { sign_in("maya") }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! do
          expect(wallet.reload.balance).to eq(200)
        end
      end

      response "422", "invalid format, unknown, already used, or the student cannot cover it" do
        let(:body) { { token_code: "NOSUCH999" } }
        before { sign_in }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end
  end

  describe "POST /api/v1/merchant_checkouts" do
    context "as merchant staff" do
      before { sign_in }

      it "reports the payment that was made" do
        scan("VALID123")

        expect(response).to have_http_status(:created)
        expect(Transaction.last).to have_attributes(user: student, merchant: merchant, amount: 50,
                                                    status: "completed")
        expect(JSON.parse(response.body).dig("checkout", "reference")).to eq(Transaction.last.reference)
      end

      it "does not let the same token be spent twice" do
        scan("VALID123")
        scan("VALID123")

        expect(response).to have_http_status(:unprocessable_content)
        expect(error_code).to eq("token_already_redeemed")
        expect(wallet.reload.balance).to eq(150)
        expect(Transaction.count).to eq(1)
      end

      it "rejects a code that is not letters and digits" do
        scan("bad code!")

        expect(response).to have_http_status(:unprocessable_content)
        expect(error_code).to eq("invalid_token_format")
      end

      it "treats a missing code as an invalid format" do
        post "/api/v1/merchant_checkouts", headers: auth_headers

        expect(response).to have_http_status(:unprocessable_content)
        expect(error_code).to eq("invalid_token_format")
      end

      it "rejects a code nobody holds" do
        scan("NOSUCH999")

        expect(response).to have_http_status(:unprocessable_content)
        expect(error_code).to eq("token_not_found")
      end

      it "rejects a token the student cannot cover and charges nothing" do
        RedemptionToken.create!(user: student, code: "BIGSPEND1", amount: 500)

        scan("BIGSPEND1")

        expect(response).to have_http_status(:unprocessable_content)
        expect(error_code).to eq("insufficient_credits")
        expect(wallet.reload.balance).to eq(200)
      end

      it "never redeems a token from another campus" do
        other_campus = Tenant.create!(name: "NYU Abu Dhabi")
        visitor = User.create!(email: "sam@nyu.edu", password: "password123", tenant: other_campus)
        Wallet.create!(user: visitor, balance: 200)
        foreign = RedemptionToken.create!(user: visitor, code: "ABUDHABI1", amount: 50)

        scan("ABUDHABI1")

        expect(response).to have_http_status(:unprocessable_content)
        expect(error_code).to eq("token_not_found")
        expect(foreign.reload).not_to be_redeemed
      end
    end

    context "as someone who is not merchant staff" do
      it "turns students away without charging anyone" do
        sign_in("maya")

        scan("VALID123")

        expect(response).to have_http_status(:forbidden)
        expect(error_code).to eq("forbidden")
        expect(wallet.reload.balance).to eq(200)
        expect(redemption_token.reload).not_to be_redeemed
      end

      it "turns away merchant accounts that are not linked to a merchant" do
        User.create!(email: "temp@nyu.edu", password: "password123", role: "merchant", tenant: tenant)
        sign_in("temp")

        scan("VALID123")

        expect(response).to have_http_status(:forbidden)
        expect(wallet.reload.balance).to eq(200)
      end
    end

    it "asks guests to sign in" do
      scan("VALID123")

      expect(response).to have_http_status(:unauthorized)
      expect(error_code).to eq("unauthorized")
    end
  end
end
