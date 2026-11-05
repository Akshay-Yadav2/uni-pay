require "rails_helper"

RSpec.describe "Redemptions", type: :request do
  include ActiveJob::TestHelper

  let(:tenant) { Tenant.create!(name: "NYU Tandon", time_zone: "America/New_York") }

  let(:student) do
    User.create!(
      name: "Riyansh Sachdev",
      email: "rs10248@nyu.edu",
      password: "password123",
      tenant: tenant,
      email_confirmed_at: Time.current
    )
  end

  let!(:wallet) { Wallet.create!(user: student, balance: 800) }
  let!(:merchant) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }

  let(:client) do
    Class.new do
      attr_reader :sent

      def initialize = @sent = []

      def send_mail(to:, subject:, body:)
        @sent << { to: to, subject: subject, body: body }
        Struct.new(:message_id).new("sg-msg-1")
      end
    end.new
  end

  before { Sendgrid::ReceiptDelivery.client = client }
  after { Sendgrid::ReceiptDelivery.client = nil }

  def sign_in(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  it "keeps the redemption form private" do
    get new_merchant_redemption_path(merchant)

    expect(response).to redirect_to(login_path)
  end

  context "when signed in" do
    before { sign_in(student) }

    it "debits the wallet and completes the transaction" do
      perform_enqueued_jobs do
        post merchant_redemption_path(merchant), params: { redemption: { amount: 50 } }
      end

      expect(Transaction.last.status).to eq("completed")
      expect(wallet.reload.balance).to eq(750)
    end

    it "emails a receipt and marks it sent" do
      perform_enqueued_jobs do
        post merchant_redemption_path(merchant), params: { redemption: { amount: 50 } }
      end

      expect(client.sent.size).to eq(1)
      expect(Receipt.last.status).to eq("sent")
    end

    it "still completes the transaction when SendGrid is down, marking the receipt failed" do
      def client.send_mail(to:, subject:, body:) = raise(StandardError, "HTTP 502 from SendGrid")

      perform_enqueued_jobs do
        post merchant_redemption_path(merchant), params: { redemption: { amount: 50 } }
      end

      expect(Transaction.last.status).to eq("completed")
      expect(wallet.reload.balance).to eq(750)
      expect(Receipt.last.status).to eq("failed")
      expect(Receipt.last.error_message).to include("502")
    end

    it "sends nothing to an address the student has not confirmed" do
      student.update!(email_confirmed_at: nil)

      perform_enqueued_jobs do
        post merchant_redemption_path(merchant), params: { redemption: { amount: 50 } }
      end

      expect(Transaction.last.status).to eq("completed")
      expect(client.sent).to be_empty
      expect(Receipt.count).to eq(0)
    end

    it "refuses a redemption larger than the balance" do
      post merchant_redemption_path(merchant), params: { redemption: { amount: 5_000 } }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(Transaction.count).to eq(0)
      expect(wallet.reload.balance).to eq(800)
    end
  end
end
