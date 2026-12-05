# frozen_string_literal: true

require "openapi_helper"

RSpec.describe "Metrics API", type: :request do
  # Midday on the campus clock. Time is frozen before anything else happens (including
  # signing in, since API tokens carry an issued-at time), so "today" can never roll over
  # to a new day in the middle of an example.
  let(:noon) { ActiveSupport::TimeZone["America/New_York"].local(2026, 11, 25, 12) }
  before { travel_to(noon) }
  after { travel_back }

  let(:tenant) { Tenant.create!(name: "NYU Tandon", time_zone: "America/New_York") }
  let!(:merchant) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }
  let!(:other_merchant) { Merchant.create!(tenant: tenant, name: "Campus Bookstore") }
  let!(:cashier) do
    User.create!(name: "Casey Cashier", email: "casey@nyu.edu", password: "password123",
                 role: "merchant", tenant: tenant, merchant: merchant)
  end
  let!(:student) do
    User.create!(name: "Maya Student", email: "maya@nyu.edu", password: "password123", tenant: tenant)
  end

  def sign_in(netid = "casey")
    post "/api/v1/session", params: { netid: netid, password: "password123" }
    @api_token = response.parsed_body.fetch("token")
  end

  def auth_headers
    @api_token ? { "Authorization" => "Bearer #{@api_token}" } : {}
  end

  let(:Authorization) { @api_token ? "Bearer #{@api_token}" : "Bearer not-signed-in" }

  def sale(amount, at:, merchant: self.merchant, status: "completed")
    Transaction.create!(user: student, merchant: merchant, kind: "redemption",
                        amount: amount, status: status, created_at: at)
  end

  def metrics(params = {})
    get "/api/v1/metrics", params: params, headers: auth_headers
    JSON.parse(response.body)
  end

  def error_code
    JSON.parse(response.body).dig("error", "code")
  end

  path "/api/v1/metrics" do
    get "Income report for the signed-in merchant" do
      tags "Merchant"
      description "Completed sales for the merchant's own campus day(s). With no dates the report covers " \
                  "today; with only an end date it covers just that day."
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      parameter name: :Authorization, in: :header, required: false, schema: { type: :string },
                description: "Bearer token from POST /api/v1/session"
      parameter name: :start_date, in: :query, required: false,
                schema: { type: :string, format: :date, example: "2026-11-24" },
                description: "First day to include (ISO 8601, campus time zone)"
      parameter name: :end_date, in: :query, required: false,
                schema: { type: :string, format: :date, example: "2026-11-25" },
                description: "Last day to include (ISO 8601, campus time zone)"

      response "200", "income report" do
        let(:start_date) { nil }
        let(:end_date) { nil }

        before do
          sale(30, at: noon - 2.hours)
          sale(20, at: noon - 1.hour)
          sale(80, at: noon - 2.days)
          sale(99, at: noon - 1.hour, status: "pending")
          sale(70, at: noon - 1.hour, merchant: other_merchant)
          sign_in
        end

        schema type: :object, required: %w[metrics], properties: {
          metrics: {
            type: :object,
            required: %w[start_date end_date time_zone total_income sales_count daily_totals recent_sales],
            properties: {
              start_date: { type: :string, format: :date, example: "2026-11-25" },
              end_date: { type: :string, format: :date, example: "2026-11-25" },
              time_zone: { type: :string, example: "America/New_York" },
              total_income: { type: :integer, example: 50, description: "Credits" },
              sales_count: { type: :integer, example: 2 },
              daily_totals: {
                type: :array,
                description: "Only days that had sales, oldest first",
                items: {
                  type: :object, required: %w[date income],
                  properties: {
                    date: { type: :string, format: :date, example: "2026-11-25" },
                    income: { type: :integer, example: 50, description: "Credits" }
                  }
                }
              },
              recent_sales: {
                type: :array,
                description: "Newest first",
                items: {
                  type: :object, required: %w[id reference amount student created_at],
                  properties: {
                    id: { type: :integer, example: 12 },
                    reference: { type: :string, example: "NYU-AB12CD34EF" },
                    amount: { type: :integer, example: 20, description: "Credits" },
                    student: { type: :string, example: "Maya Student" },
                    created_at: { type: :string, format: :date_time }
                  }
                }
              }
            }
          }
        }

        run_test! do |response|
          report = JSON.parse(response.body).fetch("metrics")
          expect(report).to include("start_date" => "2026-11-25", "end_date" => "2026-11-25",
                                    "time_zone" => "America/New_York", "total_income" => 50, "sales_count" => 2)
          expect(report["daily_totals"]).to eq([ { "date" => "2026-11-25", "income" => 50 } ])
          expect(report["recent_sales"].map { |s| s["amount"] }).to eq([ 20, 30 ])
          expect(report["recent_sales"].first).to include("student" => "Maya Student")
        end
      end

      response "401", "not signed in" do
        let(:start_date) { nil }
        let(:end_date) { nil }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "403", "the signed-in user is not merchant staff" do
        let(:start_date) { nil }
        let(:end_date) { nil }
        before { sign_in("maya") }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "422", "the dates cannot be read or the range ends before it starts" do
        let(:start_date) { "2026-11-25" }
        let(:end_date) { "2026-11-20" }
        before { sign_in }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end
  end

  describe "GET /api/v1/metrics" do
    context "as merchant staff" do
      before { sign_in }

      it "totals every day in the range, counting both end days, oldest day first" do
        sale(20, at: noon - 3.days)
        sale(40, at: noon - 1.day)
        sale(30, at: noon - 1.hour)

        report = metrics(start_date: "2026-11-24", end_date: "2026-11-25").fetch("metrics")

        expect(report).to include("total_income" => 70, "sales_count" => 2,
                                  "start_date" => "2026-11-24", "end_date" => "2026-11-25")
        expect(report["daily_totals"]).to eq([
          { "date" => "2026-11-24", "income" => 40 },
          { "date" => "2026-11-25", "income" => 30 }
        ])
      end

      it "looks at just the end date when no start date is given" do
        sale(20, at: noon - 1.day)
        sale(30, at: noon - 1.hour)

        report = metrics(end_date: "2026-11-24").fetch("metrics")

        expect(report).to include("total_income" => 20, "start_date" => "2026-11-24", "end_date" => "2026-11-24")
      end

      it "reports zero and empty lists on a day without sales" do
        report = metrics.fetch("metrics")

        expect(report).to include("total_income" => 0, "sales_count" => 0,
                                  "daily_totals" => [], "recent_sales" => [])
      end

      it "reads days on the campus clock, not UTC" do
        # 11pm in New York on the 24th is already the 25th in UTC.
        late = ActiveSupport::TimeZone["America/New_York"].local(2026, 11, 24, 23)
        sale(25, at: late)

        report = metrics(start_date: "2026-11-24", end_date: "2026-11-24").fetch("metrics")

        expect(report["total_income"]).to eq(25)
      end

      it "rejects a range that ends before it starts" do
        metrics(start_date: "2026-11-25", end_date: "2026-11-20")

        expect(response).to have_http_status(:unprocessable_content)
        expect(error_code).to eq("invalid_date_range")
        expect(JSON.parse(response.body).dig("error", "message")).to eq("Invalid date range.")
      end

      it "rejects dates that cannot be read" do
        metrics(start_date: "not-a-date")

        expect(response).to have_http_status(:unprocessable_content)
        expect(error_code).to eq("invalid_date_range")
      end

      it "only ever shows this merchant's sales" do
        sale(70, at: noon - 1.hour, merchant: other_merchant)

        expect(metrics.dig("metrics", "total_income")).to eq(0)
      end
    end

    context "as someone who is not merchant staff" do
      it "turns students away without showing any figures" do
        sale(30, at: noon - 1.hour)
        sign_in("maya")

        metrics

        expect(response).to have_http_status(:forbidden)
        expect(error_code).to eq("forbidden")
        expect(response.body).not_to include("total_income")
      end

      it "turns away merchant accounts that are not linked to a merchant" do
        User.create!(email: "temp@nyu.edu", password: "password123", role: "merchant", tenant: tenant)
        sign_in("temp")

        metrics

        expect(response).to have_http_status(:forbidden)
      end
    end

    it "asks guests to sign in" do
      metrics

      expect(response).to have_http_status(:unauthorized)
      expect(error_code).to eq("unauthorized")
    end
  end
end
