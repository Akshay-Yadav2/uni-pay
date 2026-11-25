require "rails_helper"

RSpec.describe "Event check-in API", type: :request do
  let(:tandon) { Tenant.create!(name: "NYU Tandon") }
  let(:student) { User.create!(email: "student@nyu.edu", password: "password123", tenant: tandon) }
  let!(:wallet) { Wallet.create!(user: student, balance: 100) }
  let(:event) do
    Event.create!(title: "HackNYU", event_date: 1.hour.ago, credit_amount: 25,
                  checkin_closes_at: 2.hours.from_now, tenant: tandon)
  end

  def auth_headers(user = student)
    { "Authorization" => "Bearer #{ApiAccessToken.issue(user: user)}" }
  end

  def json_body
    response.parsed_body
  end

  describe "GET /api/v1/checkins/:token" do
    it "requires a token" do
      get "/api/v1/checkins/#{event.checkin_token}", as: :json
      expect(response).to have_http_status(:unauthorized)
    end

    it "shows the event, its reward and that it can be claimed" do
      get "/api/v1/checkins/#{event.checkin_token}", headers: auth_headers, as: :json

      expect(response).to have_http_status(:ok)
      expect(json_body["event"]).to include("title" => "HackNYU", "credit_amount" => 25, "campus" => "NYU Tandon")
      expect(json_body["status"]).to eq("available")
    end

    it "says when the student already checked in" do
      EventCheckin.create!(user: student, event: event)
      get "/api/v1/checkins/#{event.checkin_token}", headers: auth_headers, as: :json
      expect(json_body["status"]).to eq("already_checked_in")
    end

    it "says when check-in has closed" do
      event.update!(checkin_closes_at: 1.minute.ago)
      get "/api/v1/checkins/#{event.checkin_token}", headers: auth_headers, as: :json
      expect(json_body["status"]).to eq("closed")
    end

    it "says when the event belongs to another campus" do
      stern_student = User.create!(email: "ben@nyu.edu", password: "password123", tenant: Tenant.create!(name: "NYU Stern"))
      get "/api/v1/checkins/#{event.checkin_token}", headers: auth_headers(stern_student), as: :json
      expect(json_body["status"]).to eq("other_campus")
    end

    it "returns 404 for an unknown code" do
      get "/api/v1/checkins/not-a-real-code", headers: auth_headers, as: :json

      expect(response).to have_http_status(:not_found)
      expect(json_body.dig("error", "code")).to eq("invalid_qr_code")
    end
  end

  describe "POST /api/v1/checkins/:token" do
    it "pays the event credits and returns the new balance" do
      expect { post "/api/v1/checkins/#{event.checkin_token}", headers: auth_headers, as: :json }
        .to change { wallet.reload.balance }.by(25)
        .and change(EventCheckin, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(json_body["checkin"]).to include("event_title" => "HackNYU", "credits_earned" => 25, "balance" => 125)
    end

    it "refuses a second claim with 409" do
      post "/api/v1/checkins/#{event.checkin_token}", headers: auth_headers, as: :json

      expect { post "/api/v1/checkins/#{event.checkin_token}", headers: auth_headers, as: :json }
        .not_to change { wallet.reload.balance }
      expect(response).to have_http_status(:conflict)
      expect(json_body.dig("error", "code")).to eq("already_checked_in")
    end

    it "refuses after check-in closes with 422" do
      event.update!(checkin_closes_at: 1.minute.ago)

      post "/api/v1/checkins/#{event.checkin_token}", headers: auth_headers, as: :json

      expect(response).to have_http_status(:unprocessable_content)
      expect(json_body.dig("error", "code")).to eq("checkin_closed")
      expect(wallet.reload.balance).to eq(100)
    end

    it "refuses students from another campus with 403" do
      stern_student = User.create!(email: "ben@nyu.edu", password: "password123", tenant: Tenant.create!(name: "NYU Stern"))

      post "/api/v1/checkins/#{event.checkin_token}", headers: auth_headers(stern_student), as: :json

      expect(response).to have_http_status(:forbidden)
      expect(json_body.dig("error", "code")).to eq("other_campus")
      expect(EventCheckin.count).to eq(0)
    end

    it "lets any campus claim a university-wide event" do
      open_event = Event.create!(title: "Welcome Week", credit_amount: 20, checkin_closes_at: 1.hour.from_now)

      post "/api/v1/checkins/#{open_event.checkin_token}", headers: auth_headers, as: :json

      expect(response).to have_http_status(:created)
      expect(wallet.reload.balance).to eq(120)
    end

    it "returns 404 for an unknown code" do
      post "/api/v1/checkins/not-a-real-code", headers: auth_headers, as: :json
      expect(response).to have_http_status(:not_found)
    end
  end
end
