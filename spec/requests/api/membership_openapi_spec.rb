# frozen_string_literal: true

require "openapi_helper"

RSpec.describe "Membership API documentation", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:student) { User.create!(name: "Fiona Free", email: "ff-membership@nyu.edu", password: "password123", tenant: tenant) }
  let!(:wallet) { Wallet.create!(user: student, balance: 250) }
  let(:Authorization) { "Bearer #{ApiAccessToken.issue(user: student)}" }

  path "/api/v1/membership" do
    get "Show the signed-in student's plan and the VIP offer" do
      tags "Membership"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Returns the current tier with its daily send limit, and what upgrading to " \
                  "NYU Violet VIP costs. Upgrade with PATCH /api/v1/users/{id}."

      response "200", "membership shown" do
        schema "$ref" => "#/components/schemas/Membership"

        run_test! do
          membership = response.parsed_body.fetch("membership")
          expect(membership).to include(
            "tier" => "free", "plan_name" => "Free", "daily_transfer_limit" => 50
          )
          expect(membership.fetch("vip_offer")).to include(
            "plan_name" => "NYU Violet VIP", "cost" => 200, "daily_transfer_limit" => 500, "affordable" => true
          )
        end
      end

      response "401", "missing or invalid token" do
        let(:Authorization) { "Bearer not-a-token" }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end
  end

  it "shows no VIP offer to a student who is already VIP" do
    student.update!(tier: "vip")

    get "/api/v1/membership", headers: { "Authorization" => Authorization() }

    membership = response.parsed_body.fetch("membership")
    expect(membership).to include("tier" => "vip", "plan_name" => "NYU Violet VIP", "daily_transfer_limit" => 500)
    expect(membership["vip_offer"]).to be_nil
  end

  it "marks the offer unaffordable when the wallet is short of credits" do
    wallet.update!(balance: 150)

    get "/api/v1/membership", headers: { "Authorization" => Authorization() }

    expect(response.parsed_body.dig("membership", "vip_offer", "affordable")).to be(false)
  end
end
