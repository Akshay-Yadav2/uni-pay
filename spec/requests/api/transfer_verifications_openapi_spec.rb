# frozen_string_literal: true

require "openapi_helper"

RSpec.describe "Transfer SMS verification API", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon", sms_verification_threshold: 300) }
  let(:sender) do
    User.create!(name: "Riyansh Sachdev", email: "rs10248@nyu.edu", password: "password123", tenant: tenant,
                 phone_number: "+15550001234", phone_verified_at: Time.current)
      .tap { |user| user.create_wallet!(balance: 1_000) }
  end
  let(:recipient) do
    User.create!(name: "Hena Patel", email: "hp2991@nyu.edu", password: "password123", tenant: tenant)
      .tap { |user| user.create_wallet!(balance: 0) }
  end
  let(:pending_transfer) do
    Transfer.create!(sender: sender, recipient: recipient, amount: 400, status: "pending_verification")
  end
  let(:sms_client) do
    Class.new do
      attr_reader :messages

      def initialize = (@messages = [])

      def deliver(to:, body:)
        @messages << body
        Struct.new(:sid).new("SM#{@messages.size}")
      end

      def last_code = @messages.last[/\d{6}/]
    end.new
  end
  let(:Authorization) { "Bearer #{ApiAccessToken.issue(user: sender)}" }
  let(:transfer_id) { pending_transfer.id }

  before do
    Twilio::VerificationSender.client = sms_client
    Twilio::VerificationSender.new(pending_transfer).call
  end

  after { Twilio::VerificationSender.client = nil }

  path "/api/v1/transfers/{transfer_id}/verification" do
    parameter name: :transfer_id, in: :path, type: :integer,
              description: "The id returned by POST /api/v1/transactions when it answered 202"

    post "Confirm a large transfer with the SMS code" do
      tags "SMS verification"
      consumes "application/json"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Transfers at or above the campus SMS threshold wait in pending_verification until the " \
                  "sender enters the 6-digit code texted to their verified phone. A code lasts 10 minutes; " \
                  "three wrong codes cancel the transfer."
      parameter name: :body, in: :body, schema: {
        type: :object, required: %w[code], properties: { code: { type: :string, example: "424242" } }
      }

      let(:body) { { code: sms_client.last_code } }

      response "200", "code accepted and transfer completed" do
        schema type: :object,
               required: %w[transaction wallet],
               properties: {
                 transaction: {
                   type: :object,
                   required: %w[id reference amount fee recipient status],
                   properties: {
                     id: { type: :integer }, reference: { type: :string }, amount: { type: :integer },
                     fee: { type: :integer }, recipient: { type: :string },
                     status: { type: :string, example: "completed" }
                   }
                 },
                 wallet: { "$ref" => "#/components/schemas/Wallet" }
               }

        run_test! do
          expect(pending_transfer.reload.status).to eq("completed")
          expect(recipient.wallet.reload.balance).to eq(400)
        end
      end

      response "400", "no code sent" do
        let(:body) { {} }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "401", "not signed in" do
        let(:Authorization) { nil }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "403", "third wrong code: the transfer is cancelled" do
        let(:body) { { code: "000000" } }

        before { pending_transfer.sms_verification.update!(attempts: 2) }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! do |response|
          expect(response.parsed_body.dig("error", "code")).to eq("verification_locked")
          expect(pending_transfer.reload.status).to eq("cancelled")
          expect(sender.wallet.reload.balance).to eq(1_000)
        end
      end

      response "404", "not a transfer the signed-in student sent" do
        let(:Authorization) { "Bearer #{ApiAccessToken.issue(user: recipient)}" }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "409", "the transfer is not waiting for a code" do
        before { pending_transfer.update!(status: "cancelled") }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! do |response|
          expect(response.parsed_body.dig("error", "code")).to eq("not_pending_verification")
        end
      end

      response "410", "the code has expired; ask for a new one" do
        before { pending_transfer.sms_verification.update!(expires_at: 1.minute.ago) }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! do
          expect(pending_transfer.reload.status).to eq("pending_verification")
        end
      end

      response "422", "wrong code" do
        let(:body) { { code: "000000" } }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! do |response|
          expect(response.parsed_body["error"]).to include("code" => "invalid_code",
                                                           "details" => [ "2 attempts remaining" ])
          expect(pending_transfer.reload.status).to eq("pending_verification")
        end
      end

      response "503", "Twilio could not check the code; no attempt was used" do
        before do
          pending_transfer.sms_verification.update!(checked_by_provider: true)
          Twilio::VerificationSender.client = Class.new do
            def check_code(**) = raise(Twilio::VerifyClient::DeliveryError, "HTTP 503")
          end.new
        end

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! do
          expect(pending_transfer.sms_verification.reload.attempts).to eq(0)
        end
      end
    end
  end

  path "/api/v1/transfers/{transfer_id}/verification/resend" do
    parameter name: :transfer_id, in: :path, type: :integer

    post "Text a new SMS code for a large transfer" do
      tags "SMS verification"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Sends a fresh code and replaces the old one. Allowed once a minute, and at most " \
                  "three times per transfer."

      before { pending_transfer.sms_verification.update!(created_at: 2.minutes.ago) }

      response "202", "a new code is on its way" do
        schema type: :object,
               required: %w[sms_sent_to],
               properties: { sms_sent_to: { type: :string, example: "***-***-1234" } }

        run_test! do |response|
          expect(response.parsed_body["sms_sent_to"]).to eq("***-***-1234")
          expect(sms_client.messages.size).to eq(2)
        end
      end

      response "401", "not signed in" do
        let(:Authorization) { nil }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "404", "not a transfer the signed-in student sent" do
        let(:Authorization) { "Bearer #{ApiAccessToken.issue(user: recipient)}" }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "409", "the transfer is not waiting for a code" do
        before { pending_transfer.update!(status: "completed") }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "429", "asked again within a minute, or more than three times" do
        before { pending_transfer.sms_verification.update!(created_at: 10.seconds.ago) }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! do |response|
          expect(response.parsed_body.dig("error", "code")).to eq("resend_too_soon")
          expect(sms_client.messages.size).to eq(1)
        end
      end

      response "502", "Twilio would not send the code" do
        before do
          Twilio::VerificationSender.client = Class.new do
            def deliver(**) = raise(StandardError, "HTTP 503 from Twilio")
          end.new
        end

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! do |response|
          expect(response.parsed_body.dig("error", "code")).to eq("sms_failed")
        end
      end
    end
  end
end
