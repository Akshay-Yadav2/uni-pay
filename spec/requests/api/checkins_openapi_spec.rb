# frozen_string_literal: true

require "openapi_helper"

RSpec.describe "Event check-in API documentation", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:student) { User.create!(name: "Check-in Student", email: "checkin-api@nyu.edu", password: "password123", tenant: tenant) }
  let(:event) do
    Event.create!(title: "HackNYU", event_date: 1.hour.ago, credit_amount: 25,
                  checkin_closes_at: 2.hours.from_now, tenant: tenant)
  end
  let(:Authorization) { "Bearer #{ApiAccessToken.issue(user: student)}" }
  let(:token) { event.checkin_token }

  path "/api/v1/checkins/{token}" do
    parameter name: :token, in: :path, type: :string, required: true,
              description: "The check-in token from the event's QR code."

    get "Look up an event from its QR code" do
      tags "Event check-in"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "status is available, already_checked_in, closed or other_campus."

      documents_missing_token

      response "200", "event found" do
        schema type: :object,
               required: %w[event status],
               properties: {
                 event: {
                   type: :object,
                   required: %w[title credit_amount campus checkin_closes_at],
                   properties: {
                     title: { type: :string, example: "HackNYU" },
                     credit_amount: { type: :integer, example: 25 },
                     campus: { type: :string, nullable: true, example: "NYU Tandon" },
                     checkin_closes_at: { type: :string, format: "date-time" }
                   }
                 },
                 status: { type: :string, enum: %w[available already_checked_in closed other_campus] }
               }
        run_test!
      end

      response "404", "invalid QR code" do
        let(:token) { "not-a-real-code" }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end

    post "Claim the event's credits" do
      tags "Event check-in"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Gives the signed-in student the event's credits once, while check-in is open and only on the event's campus."

      response "201", "credits claimed" do
        before { Wallet.create!(user: student, balance: 100) }

        schema type: :object,
               required: %w[checkin],
               properties: {
                 checkin: {
                   type: :object,
                   required: %w[event_title credits_earned balance],
                   properties: {
                     event_title: { type: :string, example: "HackNYU" },
                     credits_earned: { type: :integer, example: 25 },
                     balance: { type: :integer, example: 125 }
                   }
                 }
               }
        run_test!
      end

      response "409", "already checked in" do
        before { EventCheckin.create!(user: student, event: event) }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "422", "check-in closed" do
        before { event.update!(checkin_closes_at: 1.minute.ago) }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "403", "event belongs to another campus" do
        before { student.update!(tenant: Tenant.create!(name: "NYU Stern")) }

        schema "$ref" => "#/components/schemas/ErrorResponse"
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
