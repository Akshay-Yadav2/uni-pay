require "rails_helper"

RSpec.describe "Receipts", type: :request do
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

  let!(:merchant) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }

  let!(:transaction) do
    Transaction.create!(user: student, merchant: merchant, kind: "redemption", amount: 50, status: "completed")
  end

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

  context "the receipts page" do
    before { sign_in(student) }

    it "lists the student's transactions" do
      get receipts_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Tandon Cafe")
    end

    it "marks a receipt that could not be delivered" do
      Receipt.create!(payment_transaction: transaction, recipient_email: student.email, status: "failed",
                      error_message: "HTTP 502 from SendGrid")

      get receipts_path

      expect(response.body).to include("Receipt not sent")
    end
  end

  context "delivery status from SendGrid" do
    before { sign_in(student) }

    def receipt_with(delivery_status, at: nil)
      Receipt.create!(payment_transaction: transaction, recipient_email: student.email, status: "sent",
                      sent_at: Time.current, delivery_status: delivery_status, delivery_status_at: at)
    end

    it "shows when the receipt was delivered, in the campus time zone" do
      receipt_with("delivered", at: Time.utc(2026, 11, 25, 20, 4))

      get receipts_path

      expect(response.body).to include("Delivered Nov 25, 3:04 PM")
    end

    it "shows a bounced receipt" do
      receipt_with("bounced", at: Time.utc(2026, 11, 25, 20, 4))

      get receipts_path

      expect(response.body).to include("Bounced Nov 25, 3:04 PM")
    end

    it "says a sent receipt is waiting for its delivery report" do
      receipt_with("unknown")

      get receipts_path

      expect(response.body).to include("Sent, waiting for a delivery report")
    end
  end

  context "re-sending a receipt" do
    before { sign_in(student) }

    it "emails it again and says where it went" do
      perform_enqueued_jobs do
        post transaction_receipts_path(transaction)
      end

      expect(flash[:notice]).to eq("Receipt sent to rs10248@nyu.edu")
      expect(client.sent.size).to eq(1)
    end

    it "refuses once the daily cap is reached" do
      Receipt.create!(payment_transaction: transaction, recipient_email: student.email, status: "sent",
                      resend_count: Receipt::MAX_RESENDS_PER_DAY, sent_at: Time.current)

      perform_enqueued_jobs do
        post transaction_receipts_path(transaction)
      end

      expect(flash[:alert]).to eq("You have re-sent this receipt too many times today.")
      expect(client.sent).to be_empty
    end

    it "does not claim to have sent a receipt to an unconfirmed address" do
      student.update!(email_confirmed_at: nil)

      perform_enqueued_jobs do
        post transaction_receipts_path(transaction)
      end

      expect(flash[:notice]).not_to eq("Receipt sent to rs10248@nyu.edu")
      expect(flash[:alert]).to eq("Confirm your email address before asking for receipts.")
      expect(client.sent).to be_empty
    end
  end

  context "somebody else's transaction" do
    let(:other) { User.create!(email: "ay3417@nyu.edu", password: "password123", tenant: tenant) }

    let!(:other_transaction) do
      Transaction.create!(user: other, merchant: merchant, kind: "redemption", amount: 20, status: "completed")
    end

    before { sign_in(student) }

    it "is not found rather than emailed" do
      perform_enqueued_jobs do
        post transaction_receipts_path(other_transaction)
      end

      expect(response).to have_http_status(:not_found)
      expect(client.sent).to be_empty
    end
  end
end
