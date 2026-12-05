# frozen_string_literal: true

require "openapi_helper"

RSpec.describe "Admin wallets API documentation", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:admin) do
    User.create!(name: "Campus Admin", email: "admin-api@nyu.edu", password: "password123", role: "admin", tenant: tenant)
  end
  let(:student) { User.create!(name: "Ana Lopez", email: "ana-api@nyu.edu", password: "password123", tenant: tenant) }
  let!(:student_wallet) { Wallet.create!(user: student, balance: 120) }
  let(:Authorization) { "Bearer #{ApiAccessToken.issue(user: admin)}" }

  wallet_schema = {
    type: :object,
    required: %w[id name email balance],
    properties: {
      id: { type: :integer, example: 3 },
      name: { type: :string, example: "Ana Lopez" },
      email: { type: :string, format: :email, example: "ana@nyu.edu" },
      balance: { type: :integer, example: 120 }
    }
  }

  path "/api/v1/admin/wallets" do
    get "List student wallets on the admin's campus" do
      tags "Admin"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Only wallets of students in the signed-in admin's tenant are returned."

      documents_missing_token

      response "200", "wallets listed" do
        schema type: :object,
               required: %w[campus wallets],
               properties: {
                 campus: { type: :string, nullable: true, example: "NYU Tandon" },
                 wallets: { type: :array, items: wallet_schema }
               }
        run_test!
      end

      response "403", "not an admin" do
        let(:Authorization) { "Bearer #{ApiAccessToken.issue(user: student)}" }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end
  end

  path "/api/v1/admin/wallets/{id}" do
    parameter name: :id, in: :path, type: :integer, required: true

    get "Show one student wallet on the admin's campus" do
      tags "Admin"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Admins only. A wallet's balance and its most recent ledger entries."

      let(:id) { student_wallet.id }

      documents_missing_token

      response "200", "wallet found" do
        let(:id) { student_wallet.id }

        schema type: :object,
               required: %w[wallet],
               properties: {
                 wallet: {
                   type: :object,
                   required: %w[id name email balance recent_transactions],
                   properties: wallet_schema[:properties].merge(
                     recent_transactions: { type: :array, items: { type: :object } }
                   )
                 }
               }
        run_test!
      end

      response "404", "wallet is on another campus or does not exist" do
        let(:id) do
          other = User.create!(email: "ben-api@nyu.edu", password: "password123", tenant: Tenant.create!(name: "NYU Stern"))
          Wallet.create!(user: other, balance: 75).id
        end

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end
  end
end
