# frozen_string_literal: true

require "openapi_helper"

RSpec.describe "Audit log API", type: :request do
  let(:Authorization) { @api_token ? "Bearer #{@api_token}" : nil }
  let(:admin) { User.create!(name: "Ada Admin", email: "admin@nyu.edu", password: "password123", role: "admin") }
  let(:moderator) { User.create!(name: "Mia Moderator", email: "mod@nyu.edu", password: "password123", role: "moderator") }
  let(:student) { User.create!(name: "Sam Student", email: "student@nyu.edu", password: "password123") }

  def api_sign_in(user)
    post "/api/v1/session", params: { email: user.email, password: "password123" }, as: :json
    @api_token = response.parsed_body.fetch("token")
  end

  entry_schema = {
    type: :object,
    required: %w[id event user ip_address record_type record_id changes created_at],
    properties: {
      id: { type: :integer, example: 91 },
      event: { type: :string, example: "transfer.sent" },
      user: { type: :string, nullable: true, example: "ay3417@nyu.edu" },
      ip_address: { type: :string, nullable: true, example: "127.0.0.1" },
      record_type: { type: :string, nullable: true, example: "Transfer" },
      record_id: { type: :integer, nullable: true, example: 12 },
      changes: { type: :object, example: { "amount" => 25 } },
      created_at: { type: :string, format: "date-time" }
    }
  }

  path "/api/v1/audit_logs" do
    get "Search the audit log (admins only)" do
      tags "Audit log"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Newest first, 50 per page."

      documents_missing_token

      parameter name: :event, in: :query, required: false, schema: { type: :string }, example: "transfer.sent"
      parameter name: :email, in: :query, required: false, schema: { type: :string }
      parameter name: :from, in: :query, required: false, schema: { type: :string, format: :date }
      parameter name: :to, in: :query, required: false, schema: { type: :string, format: :date }
      parameter name: :page, in: :query, required: false, schema: { type: :integer, minimum: 1 }

      let(:event) { nil }
      let(:email) { nil }
      let(:from) { nil }
      let(:to) { nil }
      let(:page) { nil }

      response "200", "matching entries" do
        let(:event) { "transfer.sent" }

        before do
          AuditLog.create!(event: "transfer.sent", user: student, ip_address: "10.0.0.1", audited_changes: { "amount" => 25 })
          AuditLog.create!(event: "role.changed", user: student, ip_address: "10.0.0.1")
          api_sign_in(admin)
        end

        schema type: :object, required: %w[entries page next_page],
               properties: { entries: { type: :array, items: entry_schema },
                             page: { type: :integer, example: 1 }, next_page: { type: :integer, nullable: true } }

        run_test! do
          expect(response.parsed_body["entries"].map { |e| e["event"] }).to eq([ "transfer.sent" ])
          expect(response.parsed_body["entries"].first).to include("user" => "student@nyu.edu", "changes" => { "amount" => 25 })
          expect(response.parsed_body["next_page"]).to be_nil
        end
      end

      response "403", "moderators and students cannot read the audit log" do
        before { api_sign_in(moderator) }
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "422", "end date before start date" do
        let(:from) { "2026-11-10" }
        let(:to) { "2026-11-01" }
        before { api_sign_in(admin) }
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! { expect(response.parsed_body.dig("error", "message")).to eq("End date must be after start date") }
      end
    end
  end

  path "/api/v1/audit_logs/{id}" do
    parameter name: :id, in: :path, type: :integer

    get "One audit log entry" do
      tags "Audit log"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Admins only. Shows who did what, to which record, from which IP, with the before/after values."

      documents_missing_token

      let(:id) { AuditLog.create!(event: "auth.login", user: student, ip_address: "10.0.0.1").id }

      response "200", "entry found" do
        before { api_sign_in(admin) }
        schema type: :object, required: %w[entry], properties: { entry: entry_schema }
        run_test! { expect(response.parsed_body.dig("entry", "event")).to eq("auth.login") }
      end

      response "404", "no such entry" do
        let(:id) { 0 }
        before { api_sign_in(admin) }
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end
  end
end
