# frozen_string_literal: true

require "openapi_helper"

RSpec.describe "Marketplace API documentation", type: :request do
  let(:Authorization) { @api_token ? "Bearer #{@api_token}" : nil }
  let(:tenant) { Tenant.create!(name: "API Marketplace Campus") }

  let(:student) do
    User.create!(
      name: "Marketplace Student",
      email: "marketplace-api@nyu.edu",
      password: "password123",
      role: "student",
      tier: "free",
      tenant: tenant
    )
  end

  let(:admin) do
    User.create!(
      name: "Marketplace Admin",
      email: "marketplace-admin@nyu.edu",
      password: "password123",
      role: "admin",
      tier: "free",
      tenant: tenant
    )
  end

  let(:wallet) { Wallet.create!(user: student, balance: 500) }

  let(:item) do
    MarketplaceItem.create!(
      tenant: tenant,
      name: "NYU Hoodie",
      credit_cost: 100,
      required_tier: "free",
      listed: true
    )
  end

  def sign_in_marketplace_user(user)
    post "/api/v1/session", params: {
      email: user.email,
      password: "password123"
    }, as: :json

    expect(response).to have_http_status(:ok)
    @api_token = response.parsed_body.fetch("token")
  end

  item_schema = {
    type: :object,
    required: %w[id name credit_cost required_tier available],
    properties: {
      id: { type: :integer, example: 1 },
      name: { type: :string, example: "NYU Hoodie" },
      credit_cost: { type: :integer, example: 100 },
      required_tier: {
        type: :string,
        nullable: true,
        example: "free"
      },
      available: { type: :boolean, example: true }
    }
  }

  path "/api/v1/marketplace_items" do
    get "Browse marketplace items" do
      tags "Marketplace"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]

      description "Returns listed marketplace items belonging to the signed-in user's campus."

      parameter name: :tier,
                in: :query,
                required: false,
                schema: {
                  type: :string,
                  enum: %w[free vip]
                },
                description: "Filter by membership tier."

      response "200", "marketplace catalog loaded" do
        let(:tier) { "free" }

        before do
          item
          sign_in_marketplace_user(student)
        end

        schema type: :object,
               required: %w[items],
               properties: {
                 items: {
                   type: :array,
                   items: item_schema
                 }
               }

        run_test!
      end

      response "401", "not signed in" do
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end

    post "Create a marketplace item" do
      tags "Marketplace"
      consumes "application/json"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]

      description "Creates a marketplace item for the current campus. Requires an administrator."

      parameter name: :payload,
                in: :body,
                required: true,
                schema: {
                  type: :object,
                  required: %w[marketplace_item],
                  properties: {
                    marketplace_item: {
                      type: :object,
                      required: %w[name credit_cost],
                      properties: {
                        name: {
                          type: :string,
                          example: "NYU Hoodie"
                        },
                        credit_cost: {
                          type: :integer,
                          minimum: 1,
                          example: 100
                        },
                        required_tier: {
                          type: :string,
                          nullable: true,
                          example: "free"
                        }
                      }
                    }
                  }
                }

      let(:payload) do
        {
          marketplace_item: {
            name: "NYU Hoodie",
            credit_cost: 100,
            required_tier: "free"
          }
        }
      end

      response "201", "marketplace item created" do
        before { sign_in_marketplace_user(admin) }

        schema type: :object,
               required: %w[item],
               properties: {
                 item: item_schema
               }

        run_test!
      end

      response "400", "missing marketplace item parameters" do
        let(:payload) { {} }

        before { sign_in_marketplace_user(admin) }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "401", "not signed in" do
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "403", "administrator permission required" do
        before { sign_in_marketplace_user(student) }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "422", "invalid marketplace item details" do
        let(:payload) do
          {
            marketplace_item: {
              name: "",
              credit_cost: 100,
              required_tier: "free"
            }
          }
        end

        before { sign_in_marketplace_user(admin) }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end
  end

  path "/api/v1/marketplace_items/{marketplace_item_id}/redemption" do
    post "Redeem a marketplace reward" do
      tags "Marketplace"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]

      description "Redeems an eligible reward, deducts credits, and records a wallet ledger entry."

      parameter name: :marketplace_item_id,
                in: :path,
                required: true,
                schema: { type: :integer },
                description: "Marketplace item ID."

      let(:marketplace_item_id) { item.id }

      response "201", "reward successfully redeemed" do
        before do
          wallet
          sign_in_marketplace_user(student)
        end

        schema type: :object,
               required: %w[redemption],
               properties: {
                 redemption: {
                   type: :object,
                   required: %w[
                     id
                     marketplace_item_id
                     name
                     credits_spent
                     remaining_balance
                   ],
                   properties: {
                     id: { type: :integer, example: 1 },
                     marketplace_item_id: {
                       type: :integer,
                       example: 1
                     },
                     name: {
                       type: :string,
                       example: "NYU Hoodie"
                     },
                     credits_spent: {
                       type: :integer,
                       example: 100
                     },
                     remaining_balance: {
                       type: :integer,
                       example: 400
                     }
                   }
                 }
               }

        run_test!
      end

      response "401", "not signed in" do
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "403", "membership tier not eligible" do
        before do
          wallet
          item.update!(required_tier: "vip")
          sign_in_marketplace_user(student)
        end

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "404", "marketplace item not found" do
        let(:marketplace_item_id) { 999999 }

        before { sign_in_marketplace_user(student) }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "409", "reward already redeemed" do
        before do
          wallet
          sign_in_marketplace_user(student)

          MarketplaceRedemption.redeem!(
            user: student,
            marketplace_item: item
          )
        end

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "422", "insufficient credits or unavailable reward" do
        before do
          wallet.update!(balance: 50)
          sign_in_marketplace_user(student)
        end

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end
  end
end
