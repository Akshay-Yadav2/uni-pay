# frozen_string_literal: true

require "openapi_helper"

RSpec.describe "Receipts API", type: :request do
  include ActiveJob::TestHelper

  let(:tenant) { Tenant.create!(name: "NYU Tandon", time_zone: "America/New_York") }
  let(:student) do
    User.create!(name: "Riyansh Sachdev", email: "rs10248@nyu.edu", password: "password123", tenant: tenant,
                 email_confirmed_at: Time.current)
  end
  let(:other_student) do
    User.create!(name: "Hena Patel", email: "hp2991@nyu.edu", password: "password123", tenant: tenant,
                 email_confirmed_at: Time.current)
  end
  let(:merchant) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }
  let!(:payment) do
    Transaction.create!(user: student, merchant: merchant, kind: "redemption", amount: 50, status: "completed")
  end
  let(:email_client) do
    Class.new do
      attr_reader :sent

      def initialize = (@sent = [])

      def send_mail(to:, subject:, body:)
        @sent << to
        Struct.new(:message_id).new("msg-#{@sent.size}")
      end
    end.new
  end
  let(:Authorization) { "Bearer #{ApiAccessToken.issue(user: student)}" }

  before { Sendgrid::ReceiptDelivery.client = email_client }
  after { Sendgrid::ReceiptDelivery.client = nil }

  receipt_schema = {
    type: :object,
    required: %w[transaction_id reference merchant amount kind created_at receipt_status delivery_status],
    properties: {
      transaction_id: { type: :integer, example: 12 },
      reference: { type: :string, example: "NYU-7K2Q9XW4AB" },
      merchant: { type: :string, example: "Tandon Cafe" },
      amount: { type: :integer, example: 50 },
      kind: { type: :string, enum: %w[redemption payment] },
      created_at: { type: :string, format: "date-time" },
      receipt_status: { type: :string, enum: %w[none pending sent failed], example: "sent" },
      sent_at: { type: :string, format: "date-time", nullable: true },
      delivery_status: {
        type: :string, enum: %w[unknown delivered deferred bounced dropped], nullable: true, example: "delivered",
        description: "What SendGrid's delivery webhook last reported; null when there is no receipt"
      },
      delivery_status_at: { type: :string, format: "date-time", nullable: true }
    }
  }

  path "/api/v1/receipts" do
    get "List the signed-in student's payments and their email receipts" do
      tags "Receipts"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "One row per payment, newest first, with the status of its latest emailed receipt."

      response "200", "receipts listed" do
        before do
          Receipt.create!(payment_transaction: payment, recipient_email: student.email, status: "sent",
                          sent_at: Time.current, delivery_status: "delivered", delivery_status_at: Time.current)
          Transaction.create!(user: other_student, merchant: merchant, kind: "redemption", amount: 9,
                              status: "completed")
        end

        schema type: :object, required: %w[receipts], properties: { receipts: { type: :array, items: receipt_schema } }

        run_test! do |response|
          rows = response.parsed_body["receipts"]
          expect(rows.map { |row| row["transaction_id"] }).to eq([ payment.id ])
          expect(rows.first).to include("merchant" => "Tandon Cafe", "receipt_status" => "sent",
                                        "delivery_status" => "delivered")
        end
      end

      response "401", "not signed in" do
        let(:Authorization) { nil }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end

    post "Email a payment's receipt again" do
      tags "Receipts"
      consumes "application/json"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Queues a fresh receipt to the student's confirmed email address. Capped at " \
                  "#{Receipt::MAX_RESENDS_PER_DAY} resends per payment per day."
      parameter name: :body, in: :body, schema: {
        type: :object, required: %w[transaction_id], properties: { transaction_id: { type: :integer } }
      }

      let(:body) { { transaction_id: payment.id } }

      response "202", "receipt queued" do
        schema type: :object, required: %w[receipt], properties: { receipt: receipt_schema }

        run_test! do |response|
          expect(response.parsed_body.dig("receipt", "receipt_status")).to eq("pending")
          expect(enqueued_jobs.map { |job| job[:job] }).to include(DeliverReceiptJob)
          expect(payment.receipts.last.resend_count).to eq(1)
        end
      end

      response "400", "no transaction_id sent" do
        let(:body) { {} }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "401", "not signed in" do
        let(:Authorization) { nil }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "404", "not one of the signed-in student's payments" do
        let(:Authorization) { "Bearer #{ApiAccessToken.issue(user: other_student)}" }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "422", "the student has not confirmed their email address" do
        before { student.update!(email_confirmed_at: nil) }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! do |response|
          expect(response.parsed_body.dig("error", "code")).to eq("email_unconfirmed")
          expect(payment.receipts).to be_empty
        end
      end

      response "429", "already resent the maximum number of times today" do
        before do
          Receipt.create!(payment_transaction: payment, recipient_email: student.email, status: "sent",
                          resend_count: Receipt::MAX_RESENDS_PER_DAY)
        end

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! do |response|
          expect(response.parsed_body.dig("error", "code")).to eq("resend_limit_reached")
        end
      end
    end
  end
end
