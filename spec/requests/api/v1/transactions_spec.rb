# frozen_string_literal: true

require "openapi_helper"

RSpec.describe "Transactions API", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let!(:student) do
    User.create!(name: "Jayant Katiyar", email: "jk7425@nyu.edu", password: "password123", tier: "vip", tenant: tenant)
      .tap { |user| user.create_wallet!(balance: 600) }
  end

  # The API uses JWT bearer tokens (#125): sign in through the API and send the token back.
  def sign_in(netid = "jk7425")
    post "/api/v1/session", params: { netid: netid, password: "password123" }
    @api_token = response.parsed_body.fetch("token")
  end

  def auth_headers
    @api_token ? { "Authorization" => "Bearer #{@api_token}" } : {}
  end

  let(:Authorization) { @api_token ? "Bearer #{@api_token}" : "Bearer not-signed-in" }

  def add_entry(description, amount, type, at)
    student.wallet.ledger_entries.create!(description: description, amount: amount, entry_type: type, created_at: at)
  end

  path "/api/v1/transactions" do
    get "List the signed-in student's transaction history" do
      tags "Transactions"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      parameter name: :Authorization, in: :header, required: false, schema: { type: :string },
                description: "Bearer token from POST /api/v1/session"
      parameter name: :type, in: :query, required: false,
                schema: { type: :string, enum: %w[all sent received event_credit] },
                description: "Only show sent credits, received credits or event credits"
      parameter name: :page, in: :query, required: false, schema: { type: :integer, minimum: 1 },
                description: "Page number, 25 entries per page"
      description "Newest first and paginated. Filter with type=sent or type=received."

      response "200", "transaction history" do
        let(:type) { nil }
        let(:page) { nil }

        before do
          add_entry("Event: HackNYU check-in", 50, "event_credit", 3.days.ago)
          add_entry("Transfer to Abhigam Shah", -20, "transfer_out", 2.days.ago)
          add_entry("Transfer from Hena Patel", 30, "transfer_in", 1.day.ago)
          sign_in
        end

        schema type: :object, required: %w[transactions page next_page previous_page], properties: {
          transactions: { type: :array, items: { "$ref" => "#/components/schemas/Transaction" } },
          page: { type: :integer, example: 1 },
          next_page: { type: :integer, nullable: true, example: 2 },
          previous_page: { type: :integer, nullable: true, example: nil }
        }

        run_test! do |response|
          body = JSON.parse(response.body)
          expect(body["transactions"].map { |t| t["title"] })
            .to eq([ "Transfer from Hena Patel", "Transfer to Abhigam Shah", "Event: HackNYU check-in" ])
          expect(body["page"]).to eq(1)
          expect(body["next_page"]).to be_nil
        end
      end

      response "401", "not signed in" do
        let(:type) { nil }
        let(:page) { nil }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end
  end

  path "/api/v1/transactions" do
    post "Send credits to another student on the same campus" do
      tags "Transactions"
      consumes "application/json"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      parameter name: :Authorization, in: :header, required: false, schema: { type: :string },
                description: "Bearer token from POST /api/v1/session"
      description "Moves credits between wallets on the same campus. Big sends need a verified phone and answer 202 until the SMS code is confirmed."
      parameter name: :body, in: :body, required: true, schema: {
        type: :object,
        required: %w[amount],
        properties: {
          recipient_id: { type: :integer, example: 7 },
          recipient_name: { type: :string, example: "Abhigam Shah" },
          amount: { type: :integer, minimum: 1, example: 50 }
        }
      }
      let!(:recipient) { User.create!(name: "Abhigam Shah", email: "as23662@nyu.edu", password: "password123", tenant: tenant) }
      let(:body) { { recipient_id: recipient.id, amount: 50 } }
      let(:sent) do
        { type: :object, required: %w[transaction wallet], properties: {
          transaction: { type: :object, required: %w[id reference amount fee recipient status], properties: {
            id: { type: :integer }, reference: { type: :string }, amount: { type: :integer },
            fee: { type: :integer }, recipient: { type: :string }, status: { type: :string }
          } },
          wallet: { "$ref" => "#/components/schemas/Wallet" }
        } }
      end

      response "201", "credits sent" do
        before { sign_in }
        schema type: :object, required: %w[transaction wallet]
        run_test!
      end

      response "202", "waiting for the SMS code (amount at or above the campus threshold)" do
        before do
          tenant.update!(sms_verification_threshold: 30)
          student.update!(phone_number: "+15550001234", phone_verified_at: Time.current)
          Twilio::VerificationSender.client = Class.new { def deliver(**) = Struct.new(:sid).new("SM1") }.new
          sign_in
        end
        after { Twilio::VerificationSender.client = nil }
        schema type: :object, required: %w[transaction wallet]
        run_test!
      end

      response "401", "not signed in" do
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "403", "over the daily limit, or a big send without a verified phone" do
        before do
          student.update!(tier: "free")
          Transfer.create!(sender: student, recipient: recipient, amount: 40, status: "completed")
          sign_in
        end
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "404", "recipient not found on this campus" do
        let(:body) { { recipient_id: 999_999, amount: 50 } }
        before { sign_in }
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "422", "balance too low or invalid amount" do
        before do
          student.wallet.update!(balance: 10)
          sign_in
        end
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end
  end

  describe "GET /api/v1/transactions filters and pages" do
    before { sign_in }

    it "keeps only sent credits when filtered by sent" do
      add_entry("Transfer to Abhigam Shah", -20, "transfer_out", 2.days.ago)
      add_entry("Transfer from Hena Patel", 30, "transfer_in", 1.day.ago)

      get "/api/v1/transactions", params: { type: "sent" }, headers: auth_headers

      expect(JSON.parse(response.body)["transactions"].map { |t| t["title"] }).to eq([ "Transfer to Abhigam Shah" ])
    end

    it "pages 25 entries at a time and points to the next page" do
      30.times { |i| add_entry("Entry #{i + 1}", 10, "event_credit", (30 - i).hours.ago) }

      get "/api/v1/transactions", params: { page: 2 }, headers: auth_headers

      body = JSON.parse(response.body)
      expect(body["transactions"].size).to eq(5)
      expect(body["previous_page"]).to eq(1)
      expect(body["next_page"]).to be_nil
    end

    it "never shows another student's entries" do
      other = User.create!(email: "as23662@nyu.edu", password: "password123", tenant: tenant)
      other.create_wallet!(balance: 0).ledger_entries.create!(description: "Someone else", amount: 5,
                                                             entry_type: "event_credit")

      get "/api/v1/transactions", headers: auth_headers

      expect(response.body).not_to include("Someone else")
    end
  end

  describe "POST /api/v1/transactions" do
    let!(:recipient) { User.create!(name: "Abhigam Shah", email: "as23662@nyu.edu", password: "password123", tenant: tenant) }

    def send_credits(amount, to: recipient.id)
      post "/api/v1/transactions", params: { recipient_id: to, amount: amount }, headers: auth_headers
    end

    def error_code
      JSON.parse(response.body).dig("error", "code")
    end

    it "sends credits and returns 201 with the transaction and the new wallet" do
      sign_in
      send_credits(50)

      expect(response).to have_http_status(:created)
      body = JSON.parse(response.body)
      expect(body["transaction"]).to include("amount" => 50, "recipient" => "Abhigam Shah", "status" => "completed")
      expect(body["wallet"]["balance"]).to eq(550)
      expect(recipient.reload.wallet.balance).to eq(50)
    end

    it "returns 401 when nobody is signed in" do
      send_credits(50)

      expect(response).to have_http_status(:unauthorized)
    end

    it "returns 403 when the send would pass the daily limit" do
      student.update!(tier: "free")
      Transfer.create!(sender: student, recipient: recipient, amount: 40, status: "completed")
      sign_in

      send_credits(20)

      expect(response).to have_http_status(:forbidden)
      expect(error_code).to eq("daily_limit_reached")
    end

    it "returns 404 when the recipient does not exist or is on another campus" do
      outsider = User.create!(email: "abhi.other@nyu.edu", password: "password123", tenant: Tenant.create!(name: "NYU Stern"))
      sign_in

      send_credits(10, to: outsider.id)

      expect(response).to have_http_status(:not_found)
      expect(error_code).to eq("recipient_not_found")
    end

    it "finds a recipient_name typed in lowercase or as an NYU email" do
      sign_in

      post "/api/v1/transactions", params: { recipient_name: "abhigam shah", amount: 5 }, headers: auth_headers
      expect(response).to have_http_status(:created)

      post "/api/v1/transactions", params: { recipient_name: "AS23662@nyu.edu", amount: 5 }, headers: auth_headers
      expect(response).to have_http_status(:created)
      expect(recipient.reload.wallet.balance).to eq(10)
    end

    it "returns 422 when the balance is too low and moves nothing" do
      student.wallet.update!(balance: 10)
      sign_in

      send_credits(20)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(error_code).to eq("insufficient_credits")
      expect(student.wallet.reload.balance).to eq(10)
      expect(Transfer.count).to eq(0)
    end

    it "returns 422 for an amount that is not a positive whole number" do
      sign_in

      send_credits(0)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(error_code).to eq("validation_failed")
    end

    context "when the amount reaches the campus SMS threshold" do
      let(:sms_client) do
        Class.new do
          attr_reader :messages

          def initialize = @messages = []

          def deliver(to:, body:)
            @messages << { to: to, body: body }
            Struct.new(:sid).new("SM123")
          end
        end.new
      end

      before do
        tenant.update!(sms_verification_threshold: 300)
        Twilio::VerificationSender.client = sms_client
      end

      after { Twilio::VerificationSender.client = nil }

      it "texts a code and returns 202 with the transfer waiting for verification" do
        student.update!(phone_number: "+15550001234", phone_verified_at: Time.current)
        sign_in

        send_credits(400)

        expect(response).to have_http_status(:accepted)
        expect(JSON.parse(response.body)["transaction"]["status"]).to eq("pending_verification")
        expect(sms_client.messages.size).to eq(1)
        expect(student.wallet.reload.balance).to eq(600)
      end

      it "returns 403 when the sender has no verified phone" do
        sign_in

        send_credits(400)

        expect(response).to have_http_status(:forbidden)
        expect(error_code).to eq("phone_verification_required")
      end
    end
  end
end
