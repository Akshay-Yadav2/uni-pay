# frozen_string_literal: true

require "openapi_helper"

# The API version of the student Upcoming events page: what is coming up on the student's campus,
# without the check-in link or QR code (those are only shown at the event).
RSpec.describe "Upcoming events API", type: :request do
  let(:tandon) { Tenant.create!(name: "NYU Tandon") }
  let!(:student) do
    User.create!(name: "Maya Student", email: "maya@nyu.edu", password: "password123", tenant: tandon)
  end

  def sign_in
    post "/api/v1/session", params: { netid: "maya", password: "password123" }
    @api_token = response.parsed_body.fetch("token")
  end

  let(:Authorization) { @api_token ? "Bearer #{@api_token}" : "Bearer not-signed-in" }

  def event(title, starts_in:, tenant: tandon, credits: 20)
    Event.create!(title: title, tenant: tenant, event_date: starts_in.from_now,
                  checkin_closes_at: starts_in.from_now + 3.hours, credit_amount: credits)
  end

  upcoming_event_schema = {
    type: :object,
    required: %w[id title description event_date credit_amount checkin_opens_at checkin_open checked_in],
    properties: {
      id: { type: :integer, example: 1 },
      title: { type: :string, example: "Demo Day Mixer" },
      description: { type: :string, nullable: true, example: "Food and music" },
      event_date: { type: :string, format: "date-time" },
      credit_amount: { type: :integer, example: 25, description: "Credits paid for checking in" },
      checkin_opens_at: { type: :string, format: "date-time",
                          description: "Check-in opens 15 minutes before the start" },
      checkin_open: { type: :boolean, description: "Whether scanning the QR code at the event pays now" },
      checked_in: { type: :boolean, description: "Whether this student already got the credits" }
    }
  }

  path "/api/v1/upcoming_events" do
    get "Upcoming events on your campus" do
      tags "Events"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      parameter name: :Authorization, in: :header, required: false, schema: { type: :string },
                description: "Bearer token from POST /api/v1/session"
      description "Any signed-in user. Events on the user's campus whose check-in has not closed, soonest first. " \
                  "No check-in link or QR code: students earn the credits by scanning the code at the event."

      response "200", "upcoming events" do
        before do
          event("Career Fair", starts_in: 3.days, credits: 30)
          event("Hack Night", starts_in: 5.minutes)
          sign_in
        end

        schema type: :object, required: %w[events],
               properties: { events: { type: :array, items: upcoming_event_schema } }

        run_test! do
          events = response.parsed_body.fetch("events")
          expect(events.map { |e| e["title"] }).to eq([ "Hack Night", "Career Fair" ])
          expect(events.first).to include("checkin_open" => true, "checked_in" => false)
          expect(events.last).to include("checkin_open" => false, "credit_amount" => 30)
        end
      end

      response "401", "missing or invalid token" do
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end
  end

  describe "what is listed" do
    def upcoming
      get "/api/v1/upcoming_events", headers: { "Authorization" => "Bearer #{@api_token}" }
      response.parsed_body.fetch("events")
    end

    it "leaves out past events, undated events and other campuses, and never sends the check-in token" do
      Event.create!(title: "Last Week Talk", tenant: tandon, event_date: 7.days.ago,
                    checkin_closes_at: 6.days.ago, credit_amount: 10)
      Event.create!(title: "Undated Social", tenant: tandon, event_date: nil,
                    checkin_closes_at: 1.day.from_now, credit_amount: 10)
      event("Stern Social", starts_in: 1.day, tenant: Tenant.create!(name: "NYU Stern"))
      mixer = event("Demo Day Mixer", starts_in: 1.day)
      sign_in

      expect(upcoming.map { |e| e["title"] }).to eq([ "Demo Day Mixer" ])
      expect(response.body).not_to include(mixer.checkin_token)
    end

    it "marks events the student already checked in to" do
      event("Hack Night", starts_in: 5.minutes).check_in!(student)
      sign_in

      expect(upcoming.first).to include("checked_in" => true)
    end
  end

  describe "the generated docs" do
    let(:docs) { YAML.load_file(Rails.root.join("swagger/v1/swagger.yaml")) }

    it "documents the upcoming events endpoint" do
      expect(docs.dig("paths", "/api/v1/upcoming_events", "get", "summary")).to eq("Upcoming events on your campus")
    end

    it "says signing in and campus approval pay the welcome credits" do
      expect(docs.dig("paths", "/api/v1/session", "post", "description")).to include("welcome credits")
      expect(docs.dig("paths", "/api/v1/admin/users/{id}/approve_campus", "post", "description")).to include("welcome credits")
    end
  end
end
