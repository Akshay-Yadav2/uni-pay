# frozen_string_literal: true

require "openapi_helper"

RSpec.describe "Events API", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let!(:organizer) do
    User.create!(name: "Olivia Organizer", email: "olivia@nyu.edu", password: "password123",
                 role: "organizer", tenant: tenant)
  end
  let!(:student) do
    User.create!(name: "Maya Student", email: "maya@nyu.edu", password: "password123", tenant: tenant)
  end

  def sign_in(netid = "olivia")
    post "/api/v1/session", params: { netid: netid, password: "password123" }
    @api_token = response.parsed_body.fetch("token")
  end

  def auth_headers
    @api_token ? { "Authorization" => "Bearer #{@api_token}" } : {}
  end

  let(:Authorization) { @api_token ? "Bearer #{@api_token}" : "Bearer not-signed-in" }

  def event_attributes(overrides = {})
    { title: "Fall Festival", description: "Food and music", event_date: 7.days.from_now.iso8601,
      credit_amount: 25 }.merge(overrides)
  end

  def create_event(overrides = {})
    post "/api/v1/events", params: event_attributes(overrides), headers: auth_headers
  end

  def error_code
    JSON.parse(response.body).dig("error", "code")
  end

  def error_details
    JSON.parse(response.body).dig("error", "details")
  end

  # A plain local (not a let): rswag reads schemas while the file loads, before any example runs.
  event_schema = {
    type: :object,
    required: %w[id title description event_date credit_amount checkin_url qr_code],
    properties: {
      id: { type: :integer, example: 3 },
      title: { type: :string, example: "Fall Festival" },
      description: { type: :string, nullable: true, example: "Food and music" },
      event_date: { type: :string, format: :date_time },
      credit_amount: { type: :integer, example: 25, description: "Credits paid for checking in" },
      checkin_url: { type: :string, example: "http://localhost:3000/checkin/AbC123",
                     description: "The link students scan" },
      qr_code: { type: :string, description: "The check-in link as a PNG QR code, in a data: URL" }
    }
  }

  path "/api/v1/events" do
    post "Create a campus event (organizers only)" do
      tags "Events"
      description "Creates an event on the organizer's campus. Check-in stays open for three hours after the start."
      consumes "application/json"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      parameter name: :Authorization, in: :header, required: false, schema: { type: :string },
                description: "Bearer token from POST /api/v1/session"
      parameter name: :body, in: :body, required: true, schema: {
        type: :object,
        required: %w[title event_date],
        properties: {
          title: { type: :string, example: "Fall Festival" },
          description: { type: :string, example: "Food and music" },
          event_date: { type: :string, format: :date_time, example: "2026-12-05T18:00:00-05:00",
                        description: "Must be in the future" },
          credit_amount: { type: :integer, minimum: 1, maximum: Event::MAX_CREDIT_AMOUNT, example: 25,
                           description: "Credits for checking in (defaults to 10)" }
        }
      }
      let(:body) { event_attributes }

      response "201", "event created" do
        before { sign_in }

        schema type: :object, required: %w[event], properties: { event: event_schema }

        run_test! do |response|
          event = JSON.parse(response.body).fetch("event")
          expect(event).to include("title" => "Fall Festival", "credit_amount" => 25)
          expect(event["checkin_url"]).to end_with("/checkin/#{Event.last.checkin_token}")
        end
      end

      response "401", "not signed in" do
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "403", "the signed-in user is not an organizer" do
        before { sign_in("maya") }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "422", "missing title or date, a date in the past, or a bad credit amount" do
        let(:body) { event_attributes(title: "") }
        before { sign_in }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end
  end

  path "/api/v1/events/{id}" do
    get "Event details and QR check-in link (organizers only)" do
      tags "Events"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      parameter name: :Authorization, in: :header, required: false, schema: { type: :string },
                description: "Bearer token from POST /api/v1/session"
      description "Organizers and admins on the event's campus. Includes the check-in URL and QR code to display."
      parameter name: :id, in: :path, required: true, schema: { type: :integer }, description: "Event id"

      let!(:event) do
        Event.new(event_attributes(event_date: 7.days.from_now, tenant: tenant)).tap { |e| e.save!(context: :organizer) }
      end
      let(:id) { event.id }

      response "200", "event details" do
        before { sign_in }

        schema type: :object, required: %w[event], properties: { event: event_schema }

        run_test! do |response|
          payload = JSON.parse(response.body).fetch("event")
          expect(payload).to include("id" => event.id, "title" => "Fall Festival",
                                     "description" => "Food and music", "credit_amount" => 25)
          expect(payload["checkin_url"]).to end_with("/checkin/#{event.checkin_token}")
          expect(payload["qr_code"]).to start_with("data:image/png;base64,")
        end
      end

      response "401", "not signed in" do
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "403", "the signed-in user is not an organizer" do
        before { sign_in("maya") }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "404", "no such event on the organizer's campus" do
        let(:id) do
          other_campus = Tenant.create!(name: "NYU Abu Dhabi")
          Event.create!(title: "Desert Night", event_date: 3.days.from_now, credit_amount: 10,
                        checkin_closes_at: 4.days.from_now, tenant: other_campus).id
        end
        before { sign_in }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end
  end

  describe "POST /api/v1/events" do
    context "as an organizer" do
      before { sign_in }

      it "creates the event on the organizer's campus" do
        expect { create_event }.to change(Event, :count).by(1)

        expect(response).to have_http_status(:created)
        expect(Event.last).to have_attributes(title: "Fall Festival", description: "Food and music",
                                              credit_amount: 25, tenant: tenant)
      end

      it "returns the check-in link and QR code for the new event" do
        create_event

        event = JSON.parse(response.body).fetch("event")
        expect(event["id"]).to eq(Event.last.id)
        expect(event["checkin_url"]).to end_with("/checkin/#{Event.last.checkin_token}")
        expect(event["qr_code"]).to start_with("data:image/png;base64,")
      end

      it "keeps check-in open for three hours after the event starts" do
        create_event

        expect(Event.last.checkin_closes_at).to be_within(1.second).of(Event.last.event_date + 3.hours)
      end

      it "pays 10 credits for checking in when no amount is given" do
        post "/api/v1/events", params: event_attributes.except(:credit_amount), headers: auth_headers

        expect(response).to have_http_status(:created)
        expect(Event.last.credit_amount).to eq(10)
      end

      it "accepts an event without a description" do
        create_event(description: nil)

        expect(response).to have_http_status(:created)
      end

      it "ignores a campus sent by the client and uses the organizer's own" do
        other_campus = Tenant.create!(name: "NYU Abu Dhabi")

        create_event(tenant_id: other_campus.id)

        expect(Event.last.tenant).to eq(tenant)
      end

      it "rejects an event without a title and saves nothing" do
        expect { create_event(title: "") }.not_to change(Event, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(error_code).to eq("validation_failed")
        expect(error_details).to include("Title can't be blank")
      end

      it "rejects an event without a date" do
        expect { create_event(event_date: nil) }.not_to change(Event, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(error_details).to include("Event date can't be blank")
        expect(error_details).not_to include("Checkin closes at can't be blank")
      end

      it "rejects a date that cannot be read" do
        expect { create_event(event_date: "not a date") }.not_to change(Event, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(error_details).to include("Event date can't be blank")
      end

      it "rejects an event dated in the past" do
        expect { create_event(event_date: 3.days.ago.iso8601) }.not_to change(Event, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(error_details).to include("Event date must be in the future")
      end

      it "rejects a check-in reward that is not a positive whole number" do
        expect { create_event(credit_amount: 0) }.not_to change(Event, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(error_details).to include("Credit amount must be greater than 0")
      end

      it "rejects a check-in reward above the maximum" do
        expect { create_event(credit_amount: Event::MAX_CREDIT_AMOUNT + 1) }.not_to change(Event, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(error_details)
          .to include("Credit amount must be less than or equal to #{Event::MAX_CREDIT_AMOUNT}")
      end

      it "accepts a reward exactly at the maximum" do
        create_event(credit_amount: Event::MAX_CREDIT_AMOUNT)

        expect(response).to have_http_status(:created)
      end
    end

    it "turns students away without creating an event" do
      sign_in("maya")

      expect { create_event }.not_to change(Event, :count)

      expect(response).to have_http_status(:forbidden)
      expect(error_code).to eq("forbidden")
    end

    it "asks guests to sign in" do
      expect { create_event }.not_to change(Event, :count)

      expect(response).to have_http_status(:unauthorized)
      expect(error_code).to eq("unauthorized")
    end
  end

  describe "GET /api/v1/events/:id" do
    let!(:event) do
      Event.new(event_attributes(event_date: 7.days.from_now, tenant: tenant)).tap { |e| e.save!(context: :organizer) }
    end

    it "shows an event on the organizer's campus" do
      sign_in

      get "/api/v1/events/#{event.id}", headers: auth_headers

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body).dig("event", "title")).to eq("Fall Festival")
    end

    it "does not reveal an event from another campus" do
      other_campus = Tenant.create!(name: "NYU Abu Dhabi")
      foreign = Event.create!(title: "Desert Night", event_date: 3.days.from_now, credit_amount: 10,
                              checkin_closes_at: 4.days.from_now, tenant: other_campus)
      sign_in

      get "/api/v1/events/#{foreign.id}", headers: auth_headers

      expect(response).to have_http_status(:not_found)
      expect(error_code).to eq("not_found")
      expect(response.body).not_to include("Desert Night")
      expect(response.body).not_to include(foreign.checkin_token)
    end

    it "reports an unknown event as not found" do
      sign_in

      get "/api/v1/events/0", headers: auth_headers

      expect(response).to have_http_status(:not_found)
    end

    it "turns students away" do
      sign_in("maya")

      get "/api/v1/events/#{event.id}", headers: auth_headers

      expect(response).to have_http_status(:forbidden)
      expect(response.body).not_to include(event.checkin_token)
    end

    it "asks guests to sign in" do
      get "/api/v1/events/#{event.id}", headers: auth_headers

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
