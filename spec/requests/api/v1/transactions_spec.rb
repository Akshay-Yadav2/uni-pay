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
end
