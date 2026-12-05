# frozen_string_literal: true

require "openapi_helper"

RSpec.describe "Wallet API documentation", type: :request do
  transaction_schema = {
    type: :object,
    required: %w[id title amount entry_type created_at],
    properties: {
      id: { type: :integer, example: 7 },
      title: { type: :string, example: "Event: HackNYU check-in" },
      amount: { type: :integer, example: 25 },
      entry_type: { type: :string, example: "event_credit" },
      created_at: { type: :string, format: "date-time" }
    }
  }

  path "/api/v1/wallet" do
    get "Load the signed-in student's wallet" do
      tags "Wallet"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Returns the balance, tier, today's transfer allowance and the 10 most recent " \
                  "transactions. A wallet with 0 credits is created the first time it is requested."

      response "200", "wallet loaded" do
        let(:student) { User.create!(name: "Wallet Student", email: "wallet-api@nyu.edu", password: "password123") }
        let(:Authorization) { "Bearer #{ApiAccessToken.issue(user: student)}" }

        before do
          wallet = Wallet.create!(user: student, balance: 1250)
          wallet.ledger_entries.create!(amount: 25, description: "Event: HackNYU check-in", entry_type: "event_credit")
        end

        schema type: :object,
               required: %w[wallet],
               properties: {
                 wallet: {
                   type: :object,
                   required: %w[balance formatted_balance tier tier_label daily_limit remaining_daily_allowance
                                daily_limit_reached recent_transactions more_transactions],
                   properties: {
                     balance: { type: :integer, example: 1250 },
                     formatted_balance: { type: :string, example: "1,250 credits" },
                     tier: { type: :string, enum: %w[free vip], example: "free" },
                     tier_label: { type: :string, example: "Free" },
                     daily_limit: { type: :integer, example: 50 },
                     remaining_daily_allowance: { type: :integer, example: 30 },
                     daily_limit_reached: { type: :boolean, example: false },
                     recent_transactions: { type: :array, items: transaction_schema },
                     more_transactions: { type: :boolean, example: false }
                   }
                 }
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
