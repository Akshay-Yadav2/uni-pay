# frozen_string_literal: true

require "openapi_helper"

RSpec.describe "PayDrop API", type: :request do
  path "/api/v1/session" do
    post "Sign in" do
      tags "Authentication"
      consumes "application/json"
      produces "application/json"
      description "Sign in with a NetID or NYU email and password. Returns a JWT to send as Authorization: Bearer <token>. Users waiting for campus approval get 403. The first successful sign-in pays the one-time welcome credits."
      parameter name: :credentials, in: :body, required: true, schema: {
        type: :object,
        required: %w[netid password],
        properties: {
          netid: { type: :string, example: "as1234" },
          password: { type: :string, format: :password, example: "password123" }
        }
      }

      response "200", "signed in" do
        let(:credentials) { { netid: "as1234", password: "password123" } }
        let!(:user) do
          User.create!(
            name: "API Student",
            email: "as1234@nyu.edu",
            password: "password123"
          )
        end

        schema "$ref" => "#/components/schemas/AuthResponse"
        run_test!
      end

      response "401", "invalid credentials" do
        let(:credentials) { { netid: "as1234", password: "wrong-password" } }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "403", "campus approval pending" do
        let(:campus) { Tenant.create!(name: "NYU Tandon") }
        let!(:user) do
          User.create!(email: "pending@nyu.edu", password: "password123", requested_tenant: campus)
        end
        let(:credentials) { { netid: "pending", password: "password123" } }
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end

    get "Inspect the current user" do
      tags "Authentication"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Returns the user the Bearer token belongs to."

      response "200", "signed in" do
        let(:user) { User.create!(email: "current@nyu.edu", password: "password123") }
        let(:Authorization) { "Bearer #{ApiAccessToken.issue(user: user)}" }
        schema type: :object, required: %w[user], properties: {
          user: { "$ref" => "#/components/schemas/User" }
        }
        run_test!
      end

      response "401", "not signed in" do
        let(:Authorization) { nil }
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end

    delete "Sign out" do
      tags "Authentication"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Revokes the Bearer token so it cannot be used again."
      response "204", "signed out" do
        let(:user) { User.create!(email: "logout@nyu.edu", password: "password123") }
        let(:Authorization) { "Bearer #{ApiAccessToken.issue(user: user)}" }
        run_test!
      end

      response "401", "not signed in" do
        let(:Authorization) { nil }
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end
  end

  path "/api/v1/paydrop" do
    get "Load the PayDrop wallet snapshot" do
      tags "PayDrop"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Everything the PayDrop screen needs in one call: user, wallet, recent transactions and nearby recipients."

      response "200", "snapshot loaded" do
        let!(:user) do
          User.create!(
            name: "API Student",
            email: "snapshot@nyu.edu",
            password: "password123"
          )
        end

        let(:Authorization) { "Bearer #{ApiAccessToken.issue(user: user)}" }

        schema "$ref" => "#/components/schemas/PaydropSnapshot"
        run_test!
      end

      response "401", "not signed in" do
        let(:Authorization) { nil }
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end
  end

  path "/api/v1/paydrop/location" do
    patch "Update the current device location" do
      tags "PayDrop"
      consumes "application/json"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Stores the phone's latest position so nearby students can find each other for PayDrop."
      parameter name: :location, in: :body, required: true, schema: {
        type: :object,
        required: %w[latitude longitude],
        properties: {
          latitude: { type: :number, format: :double, example: 40.729513 },
          longitude: { type: :number, format: :double, example: -73.996461 }
        }
      }

      response "204", "location updated" do
        let(:location) { { latitude: 40.729513, longitude: -73.996461 } }
        let!(:user) do
          User.create!(
            name: "API Student",
            email: "location@nyu.edu",
            password: "password123"
          )
        end

        let(:Authorization) { "Bearer #{ApiAccessToken.issue(user: user)}" }

        run_test!
      end

      response "401", "not signed in" do
        let(:Authorization) { nil }
        let(:location) { { latitude: 40.729513, longitude: -73.996461 } }
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end
  end

  path "/api/v1/transfers" do
    post "Send credits" do
      tags "Transfers"
      consumes "application/json"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Sends credits to another student by recipient_id or recipient_name. Daily limits depend on the tier " \
                  "(Free 50, VIP 500). Moderators hold no credits and get 403. Admins have unlimited credits: no " \
                  "balance, fee or daily limit, but they can only send to students."
      parameter name: :transfer, in: :body, required: true, schema: {
        type: :object,
        required: %w[recipient_name amount],
        properties: {
          recipient_name: { type: :string, example: "Hena Patel" },
          amount: { type: :integer, minimum: 1, example: 25 }
        }
      }

      response "201", "transfer created" do
        let(:transfer) { { recipient_name: "Hena Patel", amount: 25 } }
        let(:tenant) { Tenant.create!(name: "API Campus") }
        let!(:sender) do
          User.create!(
            name: "API Sender",
            email: "sender-api@nyu.edu",
            password: "password123",
            tier: "vip",
            tenant: tenant
          ).tap { |user| user.create_wallet!(balance: 100) }
        end
        let!(:recipient) do
          User.create!(
            name: "Hena Patel",
            email: "recipient-api@nyu.edu",
            password: "password123",
            tenant: tenant
          )
        end

        let(:Authorization) { "Bearer #{ApiAccessToken.issue(user: sender)}" }

        schema type: :object, required: %w[transfer wallet], properties: {
          transfer: {
            type: :object,
            required: %w[id reference amount recipient status],
            properties: {
              id: { type: :integer },
              reference: { type: :string },
              amount: { type: :integer },
              recipient: { type: :string },
              status: { type: :string }
            }
          },
          wallet: { "$ref" => "#/components/schemas/Wallet" }
        }
        run_test!
      end

      response "401", "not signed in" do
        let(:Authorization) { nil }
        let(:transfer) { { recipient_name: "Hena Patel", amount: 25 } }
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "403", "moderators hold no credits" do
        let(:transfer) { { recipient_name: "Hena Patel", amount: 25 } }
        let(:moderator) do
          User.create!(name: "Mo Moderator", email: "moderator-api@nyu.edu", password: "password123",
                       role: "moderator", tenant: Tenant.create!(name: "API Campus"))
        end
        let(:Authorization) { "Bearer #{ApiAccessToken.issue(user: moderator)}" }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! { expect(response.parsed_body.dig("error", "code")).to eq("no_credits") }
      end
    end
  end
end
