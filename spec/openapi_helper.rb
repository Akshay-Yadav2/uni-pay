# frozen_string_literal: true

require "rails_helper"

# Shared rswag building blocks for the API docs.
module OpenapiDocHelpers
  # Documents (and tests) the 401 every token-protected operation returns
  # when the Bearer token is missing.
  def documents_missing_token
    response "401", "missing or invalid token" do
      let(:Authorization) { nil }

      schema "$ref" => "#/components/schemas/ErrorResponse"
      run_test!
    end
  end
end

RSpec.configure do |config|
  config.extend OpenapiDocHelpers, type: :request

  config.openapi_root = Rails.root.join("swagger").to_s
  config.openapi_format = :yaml
  config.openapi_specs = {
    "v1/swagger.yaml" => {
      openapi: "3.0.1",
      info: {
        title: "Uni Pay API",
        version: "v1",
        description: "Versioned JSON API authenticated with Bearer JWTs."
      },
      servers: [
        { url: "/", description: "The server these docs are served from" },
        { url: "http://localhost:3000", description: "Local development" }
      ],
      tags: [
        { name: "Authentication", description: "Register, sign in, inspect the current user, and revoke access." },
        { name: "PayDrop", description: "Load the wallet snapshot, update device location, and send PayDrops with the recipient's code." },
        { name: "Transfers", description: "Send credits to another user." },
        { name: "Transactions", description: "Wallet history and sending credits, as in spec section 2.6." },
        { name: "Users", description: "Upgrade the signed-in student to NYU Violet VIP." },
        { name: "Disputes", description: "Dispute a transfer, and let admins or moderators resolve it." },
        { name: "Audit log", description: "Search the audit trail. Admins only." },
        { name: "Wallet", description: "The signed-in user's balance, limits and recent activity." },
        { name: "Membership", description: "The signed-in student's plan (Free or NYU Violet VIP) and the VIP offer." },
        { name: "Marketplace", description: "Browse campus rewards by tier, list new items, and redeem them with credits." },
        { name: "Events", description: "Create campus events and look them up. Organizers and admins create." },
        { name: "Event check-in", description: "Check in to an event with the token from its QR code." },
        { name: "Pay in store", description: "Make a one-time code the student shows at a campus shop's checkout terminal." },
        { name: "Merchant", description: "Charge a student at a campus merchant and read merchant income metrics." },
        { name: "Admin", description: "Campus admin tools: student wallets, users, roles and campus approvals." },
        { name: "SMS verification", description: "Confirm or resend the texted code for a transfer above the campus SMS threshold." },
        { name: "Receipts", description: "A student's payments with their emailed receipt and delivery status, and resending one." }
      ],
      components: {
        securitySchemes: {
          bearerAuth: {
            type: :http,
            scheme: :bearer,
            bearerFormat: "JWT",
            description: "Paste the token from POST /api/v1/session or POST /api/v1/oauth/token."
          },
          oauth2: {
            type: :oauth2,
            description: "Sign in with a NetID or @nyu.edu email and password (@nyu.edu accounts only). Leave client_id and client_secret empty.",
            flows: {
              password: {
                tokenUrl: "/api/v1/oauth/token",
                scopes: {}
              }
            }
          }
        },
        schemas: {
          OAuthToken: {
            type: :object,
            required: %w[access_token token_type expires_in],
            properties: {
              access_token: { type: :string, description: "Bearer JWT for the API" },
              token_type: { type: :string, enum: %w[Bearer], example: "Bearer" },
              expires_in: { type: :integer, example: 3600, description: "Seconds until the token expires" }
            }
          },
          OAuthError: {
            type: :object,
            required: %w[error],
            properties: {
              error: { type: :string, enum: %w[invalid_request invalid_grant unsupported_grant_type], example: "invalid_grant" },
              error_description: { type: :string, example: "NetID or password is incorrect" }
            }
          },
          ErrorResponse: {
            type: :object,
            required: %w[error],
            properties: {
              error: {
                type: :object,
                required: %w[code message],
                properties: {
                  code: { type: :string, example: "unauthorized" },
                  message: { type: :string, example: "Sign in required" },
                  details: {
                    type: :array,
                    items: { type: :string },
                    example: [ "Amount must be greater than 0" ]
                  }
                }
              }
            }
          },
          User: {
            type: :object,
            required: %w[id name email tier plan_name payment_id],
            properties: {
              id: { type: :integer, example: 42 },
              name: { type: :string, example: "Abhigam Shah" },
              email: { type: :string, format: :email, example: "as1234@nyu.edu" },
              tier: { type: :string, enum: %w[free vip], example: "vip" },
              plan_name: { type: :string, example: "NYU Violet VIP" },
              payment_id: { type: :string, example: "NXXXXXX42" }
            }
          },
          AuthResponse: {
            type: :object,
            required: %w[user token],
            properties: {
              user: { "$ref" => "#/components/schemas/User" },
              token: { type: :string, description: "Send as Authorization: Bearer <token>" }
            }
          },
          RegistrationResponse: {
            type: :object,
            required: %w[user status],
            properties: {
              user: { "$ref" => "#/components/schemas/User" },
              status: { type: :string, enum: [ "pending_campus_approval" ] }
            }
          },
          Wallet: {
            type: :object,
            required: %w[balance daily_limit remaining_daily_allowance],
            properties: {
              balance: { type: :integer, example: 48250 },
              daily_limit: { type: :integer, example: 500 },
              remaining_daily_allowance: { type: :integer, example: 500 }
            }
          },
          Transaction: {
            type: :object,
            required: %w[id title amount entry_type created_at],
            properties: {
              id: { type: :integer, example: 100 },
              title: { type: :string, example: "Transfer from Hena Patel" },
              amount: { type: :integer, example: -250 },
              entry_type: { type: :string, enum: LedgerEntry::ENTRY_TYPES, example: "transfer_out",
                            description: "shop_sale is a payment a merchant took at their shop" },
              created_at: { type: :string, format: :date_time }
            }
          },
          Recipient: {
            type: :object,
            required: %w[id name payment_id verified],
            properties: {
              id: { type: :integer, example: 7 },
              name: { type: :string, example: "Hena Patel" },
              payment_id: { type: :string, example: "NXXXXXX7" },
              verified: { type: :boolean, example: true }
            }
          },
          Membership: {
            type: :object,
            required: %w[membership],
            properties: {
              membership: {
                type: :object,
                required: %w[tier plan_name daily_transfer_limit vip_offer],
                properties: {
                  tier: { type: :string, enum: %w[free vip], example: "free" },
                  plan_name: { type: :string, example: "Free" },
                  daily_transfer_limit: { type: :integer, example: 50 },
                  vip_offer: {
                    type: :object,
                    nullable: true,
                    description: "Missing (null) for students who are already VIP.",
                    required: %w[plan_name cost daily_transfer_limit affordable],
                    properties: {
                      plan_name: { type: :string, example: "NYU Violet VIP" },
                      cost: { type: :integer, example: 200, description: "Credits taken from the wallet" },
                      daily_transfer_limit: { type: :integer, example: 500 },
                      affordable: { type: :boolean, example: true, description: "Whether the wallet can pay for it now" }
                    }
                  }
                }
              }
            }
          },
          AdminUser: {
            type: :object,
            required: %w[id name email role tier campus requested_campus],
            properties: {
              id: { type: :integer, example: 12 },
              name: { type: :string, example: "Ana Lopez" },
              email: { type: :string, format: :email, example: "al1234@nyu.edu" },
              role: { type: :string, enum: User::ROLES, example: "student" },
              tier: { type: :string, enum: User::TIERS, example: "free" },
              campus: { type: :string, nullable: true, example: "NYU Tandon" },
              requested_campus: { type: :string, nullable: true, example: nil,
                                  description: "Campus the user asked to join, while the request is pending" },
              shop: { type: :string, nullable: true, example: "Tandon Cafe", description: "Shop a merchant works at" }
            }
          },
          PaydropSnapshot: {
            type: :object,
            required: %w[user wallet transactions recipients],
            properties: {
              user: { "$ref" => "#/components/schemas/User" },
              wallet: { "$ref" => "#/components/schemas/Wallet" },
              transactions: {
                type: :array,
                items: { "$ref" => "#/components/schemas/Transaction" }
              },
              recipients: {
                type: :array,
                items: { "$ref" => "#/components/schemas/Recipient" }
              }
            }
          }
        }
      },
      paths: {}
    }
  }
end
