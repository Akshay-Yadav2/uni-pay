# frozen_string_literal: true

require "openapi_helper"

RSpec.describe "Transactions API", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let!(:student) do
    User.create!(name: "Jayant Katiyar", email: "jk7425@nyu.edu", password: "password123", tier: "vip", tenant: tenant)
      .tap { |user| user.create_wallet!(balance: 600) }
  end

  def sign_in(netid = "jk7425")
    post "/api/v1/session", params: { netid: netid, password: "password123" }
  end

  def add_entry(description, amount, type, at)
    student.wallet.ledger_entries.create!(description: description, amount: amount, entry_type: type, created_at: at)
  end

  path "/api/v1/transactions" do
    get "List the signed-in student's transaction history" do
      tags "Transactions"
      produces "application/json"
      security [ { sessionCookie: [] } ]
      parameter name: :type, in: :query, required: false,
                schema: { type: :string, enum: %w[all sent received event_credit] },
                description: "Only show sent credits, received credits or event credits"
      parameter name: :page, in: :query, required: false, schema: { type: :integer, minimum: 1 },
                description: "Page number, 25 entries per page"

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

  describe "GET /api/v1/transactions filters and pages" do
    before { sign_in }

    it "keeps only sent credits when filtered by sent" do
      add_entry("Transfer to Abhigam Shah", -20, "transfer_out", 2.days.ago)
      add_entry("Transfer from Hena Patel", 30, "transfer_in", 1.day.ago)

      get "/api/v1/transactions", params: { type: "sent" }

      expect(JSON.parse(response.body)["transactions"].map { |t| t["title"] }).to eq([ "Transfer to Abhigam Shah" ])
    end

    it "pages 25 entries at a time and points to the next page" do
      30.times { |i| add_entry("Entry #{i + 1}", 10, "event_credit", (30 - i).hours.ago) }

      get "/api/v1/transactions", params: { page: 2 }

      body = JSON.parse(response.body)
      expect(body["transactions"].size).to eq(5)
      expect(body["previous_page"]).to eq(1)
      expect(body["next_page"]).to be_nil
    end

    it "never shows another student's entries" do
      other = User.create!(email: "as23662@nyu.edu", password: "password123", tenant: tenant)
      other.create_wallet!(balance: 0).ledger_entries.create!(description: "Someone else", amount: 5,
                                                             entry_type: "event_credit")

      get "/api/v1/transactions"

      expect(response.body).not_to include("Someone else")
    end
  end

  describe "POST /api/v1/transactions" do
    let!(:recipient) { User.create!(name: "Abhigam Shah", email: "as23662@nyu.edu", password: "password123", tenant: tenant) }

    def send_credits(amount, to: recipient.id)
      post "/api/v1/transactions", params: { recipient_id: to, amount: amount }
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
