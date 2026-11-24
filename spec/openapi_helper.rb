# frozen_string_literal: true

require "rails_helper"

RSpec.configure do |config|
  config.openapi_root = Rails.root.join("swagger").to_s
  config.openapi_format = :yaml
  config.openapi_specs = {
    "v1/swagger.yaml" => {
      openapi: "3.0.1",
      info: {
        title: "PayDrop API",
        version: "v1",
        description: "Session-authenticated JSON API used by the PayDrop React client."
      },
      servers: [
        { url: "http://localhost:3000" }
      ],
      tags: [
        { name: "Authentication", description: "Create, inspect, and destroy the browser session." },
        { name: "PayDrop", description: "Load the wallet snapshot and update device location." },
        { name: "Transfers", description: "Send credits to another user." },
        { name: "Transactions", description: "Wallet history and sending credits, as in spec section 2.6." },
        { name: "Users", description: "Upgrade the signed-in student to NYU Violet VIP." }
      ],
      components: {
        securitySchemes: {
          sessionCookie: {
            type: :apiKey,
            in: :cookie,
            name: "_paydrop_session"
          }
        },
        schemas: {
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
              entry_type: { type: :string, example: "transfer_out" },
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
