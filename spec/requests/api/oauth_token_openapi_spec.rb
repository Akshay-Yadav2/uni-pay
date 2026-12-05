# frozen_string_literal: true

require "openapi_helper"

RSpec.describe "OAuth token API documentation", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let!(:student) do
    User.create!(name: "Ana Lopez", email: "al1234@nyu.edu", password: "password123", tenant: tenant)
  end
  let(:form_type) { "application/x-www-form-urlencoded; charset=utf-8" }

  path "/api/v1/oauth/token" do
    post "Get an access token (OAuth 2.0 password grant)" do
      tags "Authentication"
      consumes "application/x-www-form-urlencoded", "application/json"
      produces "application/json"
      description "OAuth 2.0 token endpoint (RFC 6749, password grant). Only @nyu.edu accounts: send a NetID or an @nyu.edu email " \
                  "as username. The access_token is the same Bearer JWT that POST /api/v1/session " \
                  "returns, and lasts one hour. This is what the Authorize button uses for oauth2."
      parameter name: :token_request, in: :body, required: true, schema: {
        type: :object,
        required: %w[grant_type username password],
        properties: {
          grant_type: { type: :string, enum: %w[password], example: "password" },
          username: { type: :string, example: "al1234", description: "NetID, or an @nyu.edu email. Other domains are refused." },
          password: { type: :string, format: :password, example: "password123" }
        }
      }

      # rswag cannot form-encode a body itself, so the spec sends the encoded string.
      let(:'Content-Type') { form_type }
      let(:token_request) do
        URI.encode_www_form(grant_type: "password", username: "al1234", password: "password123")
      end

      response "200", "token issued" do
        schema "$ref" => "#/components/schemas/OAuthToken"

        run_test! do
          body = response.parsed_body
          expect(body).to include("token_type" => "Bearer", "expires_in" => 3600)
          expect(response.headers["Cache-Control"]).to include("no-store")
          expect(AuditLog.where(event: "auth.login", user: student)).to exist

          get "/api/v1/me", headers: { "Authorization" => "Bearer #{body.fetch('access_token')}" }
          expect(response.parsed_body.dig("user", "email")).to eq("al1234@nyu.edu")
        end
      end

      response "400", "wrong password (invalid_grant)" do
        let(:token_request) do
          URI.encode_www_form(grant_type: "password", username: "al1234", password: "wrong-password")
        end

        schema "$ref" => "#/components/schemas/OAuthError"
        run_test! do
          expect(response.parsed_body["error"]).to eq("invalid_grant")
          expect(AuditLog.where(event: "auth.login_failed", user: student)).to exist
        end
      end
    end
  end

  def request_token(**params)
    post "/api/v1/oauth/token", params: params
    response.parsed_body
  end

  it "accepts an NYU email as the username" do
    expect(request_token(grant_type: "password", username: "AL1234@nyu.edu", password: "password123"))
      .to include("token_type" => "Bearer")
  end

  it "accepts a JSON body too" do
    post "/api/v1/oauth/token", params: { grant_type: "password", username: "al1234", password: "password123" },
                                as: :json

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["access_token"]).to be_present
  end

  it "only signs in nyu.edu accounts" do
    %w[al1234@gmail.com al1234@nyu.edu.evil.com al1234@stern.nyu.edu].each do |username|
      body = request_token(grant_type: "password", username: username, password: "password123")

      expect(response).to have_http_status(:bad_request)
      expect(body).to include("error" => "invalid_grant", "error_description" => "Only nyu.edu accounts can sign in")
      expect(body).not_to have_key("access_token")
    end
    expect(AuditLog.where(event: "auth.login_failed").count).to eq(3)
  end

  it "rejects grant types other than password" do
    body = request_token(grant_type: "client_credentials", username: "al1234", password: "password123")

    expect(response).to have_http_status(:bad_request)
    expect(body["error"]).to eq("unsupported_grant_type")
  end

  it "asks for the missing fields" do
    expect(request_token(username: "al1234", password: "password123")["error"]).to eq("invalid_request")
    expect(request_token(grant_type: "password", username: "al1234")["error"]).to eq("invalid_request")
    expect(response).to have_http_status(:bad_request)
  end

  it "does not give a token to someone waiting for campus approval" do
    User.create!(email: "pp9999@nyu.edu", password: "password123", requested_tenant: tenant)

    body = request_token(grant_type: "password", username: "pp9999", password: "password123")

    expect(response).to have_http_status(:bad_request)
    expect(body).to include("error" => "invalid_grant", "error_description" => "Campus approval pending")
  end

  it "rejects an unknown NetID the same way as a wrong password" do
    body = request_token(grant_type: "password", username: "nobody", password: "password123")

    expect(body["error"]).to eq("invalid_grant")
    expect(AuditLog.where(event: "auth.login_failed")).to exist
  end
end
