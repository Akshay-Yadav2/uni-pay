require "rails_helper"

RSpec.describe "Authentication rate limits", type: :request do
  before { Rails.cache.clear }
  after { Rails.cache.clear }

  it "allows ten login attempts per IP, then returns 429" do
    10.times do
      post login_path, params: { email: "missing@nyu.edu", password: "wrong" }
      expect(response).to have_http_status(:unprocessable_content)
    end

    post login_path, params: { email: "missing@nyu.edu", password: "wrong" }
    expect(response).to have_http_status(:too_many_requests)
  end

  it "shares the login limit between the site and API" do
    9.times { post login_path, params: { email: "missing@nyu.edu", password: "wrong" } }
    post "/api/v1/session", params: { email: "missing@nyu.edu", password: "wrong" }, as: :json
    expect(response).to have_http_status(:unauthorized)

    post "/api/v1/session", params: { email: "missing@nyu.edu", password: "wrong" }, as: :json
    expect(response).to have_http_status(:too_many_requests)
    expect(response.parsed_body.dig("error", "code")).to eq("rate_limited")
  end

  it "limits signup without creating an account" do
    10.times { post signup_path, params: { user: {} } }
    post signup_path, params: { user: {} }
    expect(response).to have_http_status(:too_many_requests)
  end

  it "shares the signup limit with the API" do
    10.times { post signup_path, params: { user: {} } }
    post "/api/v1/registrations", params: { user: {} }, as: :json
    expect(response).to have_http_status(:too_many_requests)
    expect(response.parsed_body.dig("error", "code")).to eq("rate_limited")
  end
end
