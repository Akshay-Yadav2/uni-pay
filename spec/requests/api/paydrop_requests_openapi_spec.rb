# frozen_string_literal: true

require "openapi_helper"

RSpec.describe "PayDrop requests API", type: :request do
  let(:Authorization) { @api_token ? "Bearer #{@api_token}" : nil }
  let(:origin_lat) { 40.729513 }
  let(:origin_lng) { -73.996461 }
  let(:akshay) { User.create!(name: "Akshay Yadav", email: "ay3417@nyu.edu", password: "password123", tier: "vip") }
  let(:maya) { User.create!(name: "Maya Rao", email: "mr1234@nyu.edu", password: "password123") }
  let(:fred) { User.create!(name: "Free Fred", email: "ff9999@nyu.edu", password: "password123") }

  before do
    akshay.create_wallet!(balance: 200)
    maya.create_wallet!(balance: 50)
    fred.create_wallet!(balance: 100)
    PaydropPresence.create!(user: akshay, latitude: origin_lat, longitude: origin_lng, last_seen_at: Time.current)
    PaydropPresence.create!(user: maya, latitude: origin_lat + 0.00009, longitude: origin_lng, last_seen_at: Time.current)
  end

  def api_sign_in(user)
    post "/api/v1/session", params: { email: user.email, password: "password123" }, as: :json
    @api_token = response.parsed_body.fetch("token")
  end

  paydrop_schema = {
    type: :object,
    required: %w[id sender recipient amount status expires_at],
    properties: {
      id: { type: :integer, example: 7 },
      sender: { type: :string, example: "Akshay Yadav" },
      recipient: { type: :string, example: "Maya Rao" },
      amount: { type: :integer, example: 40 },
      status: { type: :string, enum: PaydropRequest::STATUSES, example: "pending" },
      expires_at: { type: :string, format: "date-time" },
      code: { type: :string, example: "482913", description: "Only shown to the recipient" }
    }
  }

  path "/api/v1/paydrop_requests" do
    post "Start a PayDrop to someone nearby" do
      tags "PayDrop"
      consumes "application/json"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "VIP only. The recipient must be close by. Credits move once the sender confirms the recipient's code."

      parameter name: :payload, in: :body, required: true, schema: {
        type: :object,
        required: %w[recipient_id amount],
        properties: { recipient_id: { type: :integer, example: 12 }, amount: { type: :integer, example: 40 } }
      }

      let(:payload) { { recipient_id: maya.id, amount: 40 } }

      response "201", "PayDrop started" do
        before { api_sign_in(akshay) }
        schema type: :object, required: %w[paydrop_request], properties: { paydrop_request: paydrop_schema }

        run_test! do
          body = response.parsed_body["paydrop_request"]
          expect(body).to include("recipient" => "Maya Rao", "amount" => 40, "status" => "pending")
          expect(body).not_to have_key("code")
        end
      end

      response "401", "not signed in" do
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "403", "sender is not a VIP" do
        before { api_sign_in(fred) }
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! { expect(response.parsed_body.dig("error", "code")).to eq("vip_required") }
      end

      response "422", "recipient is not nearby or the amount is invalid" do
        let(:payload) { { recipient_id: fred.id, amount: 40 } }
        before { api_sign_in(akshay) }
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! do
          expect(response.parsed_body.dig("error", "code")).to eq("not_nearby")
          expect(PaydropRequest.count).to eq(0)
        end
      end
    end
  end

  path "/api/v1/paydrop_requests/incoming" do
    get "See the PayDrop someone is sending you, with its code" do
      tags "PayDrop"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "The recipient's view of a pending PayDrop: who is sending, how much, and the code to show the sender."

      documents_missing_token

      response "200", "the newest pending PayDrop for the signed in user, or null" do
        before do
          PaydropRequest.create!(sender: akshay, recipient: maya, amount: 40)
          api_sign_in(maya)
        end
        schema type: :object, properties: { paydrop_request: paydrop_schema.merge(nullable: true) }

        run_test! do
          body = response.parsed_body["paydrop_request"]
          expect(body["sender"]).to eq("Akshay Yadav")
          expect(body["code"]).to eq(PaydropRequest.last.code)
        end
      end
    end
  end

  path "/api/v1/paydrop_requests/{id}" do
    parameter name: :id, in: :path, type: :integer

    get "Check on a PayDrop you sent" do
      tags "PayDrop"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "The sender polls this to see whether the PayDrop is pending, confirmed, expired or cancelled."

      documents_missing_token

      let(:paydrop) { PaydropRequest.create!(sender: akshay, recipient: maya, amount: 40) }
      let(:id) { paydrop.id }

      response "200", "PayDrop found" do
        before { api_sign_in(akshay) }
        schema type: :object, required: %w[paydrop_request], properties: { paydrop_request: paydrop_schema }
        run_test! { expect(response.parsed_body.dig("paydrop_request", "code")).to be_nil }
      end

      response "404", "not your PayDrop" do
        before { api_sign_in(maya) }
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end
  end

  path "/api/v1/paydrop_requests/{id}/confirm" do
    parameter name: :id, in: :path, type: :integer

    post "Confirm a PayDrop with the code from the recipient's phone" do
      tags "PayDrop"
      consumes "application/json"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Over 100 credits this answers 202 and texts the sender an SMS code, which is entered on the transfer's verify step."

      documents_missing_token

      parameter name: :payload, in: :body, required: true, schema: {
        type: :object, required: %w[code], properties: { code: { type: :string, example: "482913" } }
      }

      let(:amount) { 40 }
      let(:paydrop) { PaydropRequest.create!(sender: akshay, recipient: maya, amount: amount) }
      let(:id) { paydrop.id }
      let(:payload) { { code: paydrop.code } }

      before { api_sign_in(akshay) }

      response "200", "credits sent" do
        schema type: :object, required: %w[paydrop_request wallet],
               properties: { paydrop_request: paydrop_schema, wallet: { "$ref" => "#/components/schemas/Wallet" } }

        run_test! do
          expect(response.parsed_body.dig("paydrop_request", "status")).to eq("completed")
          expect(akshay.wallet.reload.balance).to eq(160)
          expect(maya.wallet.reload.balance).to eq(90)
        end
      end

      response "202", "SMS code sent for a PayDrop over 100 credits" do
        let(:amount) { 150 }
        let(:sms_client) do
          Class.new { def deliver(to:, body:) = Struct.new(:sid).new("SM123") }.new
        end

        before do
          Twilio::VerificationSender.client = sms_client
          akshay.update!(phone_number: "+15550001234", phone_verified_at: Time.current)
        end

        after { Twilio::VerificationSender.client = nil }

        schema type: :object, required: %w[paydrop_request transfer_id sms_sent_to],
               properties: { paydrop_request: paydrop_schema, transfer_id: { type: :integer },
                             sms_sent_to: { type: :string, example: "***-***-1234" } }

        run_test! do
          expect(response.parsed_body).to include("sms_sent_to" => "***-***-1234")
          expect(response.parsed_body.dig("paydrop_request", "status")).to eq("verifying")
          expect(akshay.wallet.reload.balance).to eq(200)
        end
      end

      response "422", "wrong code, expired or cancelled" do
        let(:payload) { { code: "000000" } }
        schema "$ref" => "#/components/schemas/ErrorResponse"

        run_test! do
          expect(response.parsed_body["error"]).to include("code" => "incorrect", "message" => "Incorrect PayDrop code")
          expect(akshay.wallet.reload.balance).to eq(200)
        end
      end
    end
  end
end
