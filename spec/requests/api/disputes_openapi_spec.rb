# frozen_string_literal: true

require "openapi_helper"

RSpec.describe "Disputes API", type: :request do
  let(:Authorization) { @api_token ? "Bearer #{@api_token}" : nil }
  let(:akshay) { User.create!(name: "Akshay Yadav", email: "ay3417@nyu.edu", password: "password123", tier: "vip") }
  let(:maya) { User.create!(name: "Maya Rao", email: "mr1234@nyu.edu", password: "password123") }
  let(:fred) { User.create!(name: "Free Fred", email: "ff9999@nyu.edu", password: "password123") }
  let(:moderator) { User.create!(name: "Mia Moderator", email: "mod@nyu.edu", password: "password123", role: "moderator") }
  let!(:transfer) { Transfer.create!(sender: akshay, recipient: maya, amount: 25, status: "completed", reference: "T-1001") }

  before do
    akshay.create_wallet!(balance: 200)
    maya.create_wallet!(balance: 50)
  end

  def api_sign_in(user)
    post "/api/v1/session", params: { email: user.email, password: "password123" }, as: :json
    @api_token = response.parsed_body.fetch("token")
  end

  def open_dispute!
    Dispute.create!(transfer: transfer, opened_by: akshay, reason: "Sent to the wrong person")
  end

  dispute_schema = {
    type: :object,
    required: %w[id transfer_reference amount reason status opened_by],
    properties: {
      id: { type: :integer, example: 3 },
      transfer_reference: { type: :string, example: "T-1001" },
      amount: { type: :integer, example: 25 },
      reason: { type: :string, example: "Sent to the wrong person" },
      status: { type: :string, enum: %w[open resolved rejected], example: "open" },
      opened_by: { type: :string, example: "ay3417@nyu.edu" },
      resolution_note: { type: :string, nullable: true },
      resolved_by: { type: :string, nullable: true }
    }
  }
  note_body = {
    type: :object, required: %w[resolution_note],
    properties: { resolution_note: { type: :string, example: "Wrong recipient, checked with both students" } }
  }

  path "/api/v1/transfers/{transfer_id}/disputes" do
    parameter name: :transfer_id, in: :path, type: :integer

    post "Dispute one of your transfers" do
      tags "Disputes"
      consumes "application/json"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "The sender of a transfer can open one dispute with a reason. Moderators and admins then reverse or reject it."

      documents_missing_token

      parameter name: :payload, in: :body, required: true, schema: {
        type: :object, required: %w[reason], properties: { reason: { type: :string, example: "Sent to the wrong person" } }
      }

      let(:transfer_id) { transfer.id }
      let(:payload) { { reason: "Sent to the wrong person" } }

      response "201", "dispute opened" do
        before { api_sign_in(akshay) }
        schema type: :object, required: %w[dispute], properties: { dispute: dispute_schema }
        run_test! { expect(transfer.disputes.count).to eq(1) }
      end

      response "404", "not your transfer" do
        before { api_sign_in(fred) }
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! { expect(Dispute.count).to eq(0) }
      end

      response "422", "missing reason or already disputed" do
        let(:payload) { { reason: "" } }
        before { api_sign_in(akshay) }
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! { expect(response.parsed_body.dig("error", "details")).to include("Reason can't be blank") }
      end
    end
  end

  path "/api/v1/disputes" do
    get "List open disputes (admins and moderators)" do
      tags "Disputes"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Disputes waiting for review, with the transfer and who opened them."

      documents_missing_token

      response "200", "open disputes, oldest first" do
        before do
          open_dispute!
          api_sign_in(moderator)
        end
        schema type: :object, required: %w[disputes], properties: { disputes: { type: :array, items: dispute_schema } }
        run_test! { expect(response.parsed_body["disputes"].map { |d| d["transfer_reference"] }).to eq([ "T-1001" ]) }
      end

      response "403", "not an admin or moderator" do
        before { api_sign_in(akshay) }
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! { expect(AuditLog.where(event: "authorization.denied", user: akshay)).to exist }
      end
    end
  end

  path "/api/v1/disputes/{id}/reverse" do
    parameter name: :id, in: :path, type: :integer

    post "Reverse the disputed transfer and give the credits back" do
      tags "Disputes"
      consumes "application/json"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Admins and moderators. Moves the credits back to the sender, closes the dispute and writes the resolution to the audit log."

      documents_missing_token
      parameter name: :payload, in: :body, required: true, schema: note_body

      let(:id) { open_dispute!.id }
      let(:payload) { { resolution_note: "Wrong recipient" } }

      before { api_sign_in(moderator) }

      response "200", "transfer reversed" do
        schema type: :object, required: %w[dispute], properties: { dispute: dispute_schema }
        run_test! do
          expect(response.parsed_body["dispute"]).to include("status" => "resolved", "resolved_by" => "mod@nyu.edu")
          expect(akshay.wallet.reload.balance).to eq(225)
          expect(transfer.reload.status).to eq("reversed")
        end
      end

      response "422", "the reversal could not be done" do
        before { maya.wallet.update!(balance: 10) }
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! do
          expect(response.parsed_body.dig("error", "message")).to eq("Recipient balance is too low to reverse this transfer")
        end
      end
    end
  end

  path "/api/v1/disputes/{id}/reject" do
    parameter name: :id, in: :path, type: :integer

    post "Reject a dispute, no credits move" do
      tags "Disputes"
      consumes "application/json"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Admins and moderators. Closes the dispute with a resolution note; the transfer stands."

      documents_missing_token
      parameter name: :payload, in: :body, required: true, schema: note_body

      let(:id) { open_dispute!.id }
      let(:payload) { { resolution_note: "The recipient was correct" } }

      before { api_sign_in(moderator) }

      response "200", "dispute rejected" do
        schema type: :object, required: %w[dispute], properties: { dispute: dispute_schema }
        run_test! do
          expect(response.parsed_body.dig("dispute", "status")).to eq("rejected")
          expect(akshay.wallet.reload.balance).to eq(200)
        end
      end

      response "422", "resolution note missing" do
        let(:payload) { { resolution_note: "" } }
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end
  end
end
