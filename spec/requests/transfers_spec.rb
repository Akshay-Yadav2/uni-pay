require "rails_helper"

RSpec.describe "Transfers", type: :request do
  # Threshold sits under the VIP daily limit of 500 so large sends can still reach it.
  let(:tenant) { Tenant.create!(name: "NYU Tandon", sms_verification_threshold: 300) }

  let(:sender) do
    User.create!(
      email: "sender@nyu.edu",
      password: "password123",
      tier: "vip",
      tenant: tenant,
      phone_number: "+15550001234",
      phone_verified_at: Time.current
    )
  end

  let!(:sender_wallet) { Wallet.create!(user: sender, balance: 2_000) }
  let!(:recipient) { User.create!(name: "Hena Patel", email: "hena@nyu.edu", password: "password123", tenant: tenant) }

  let(:sms_client) do
    Class.new do
      attr_reader :messages

      def initialize = @messages = []

      def deliver(to:, body:)
        @messages << { to: to, body: body }
        Struct.new(:sid).new("SM123")
      end
    end.new
  end

  before do
    SystemParameter.create!(key: "free_daily_transfer_limit", value: 1000)
    SystemParameter.create!(key: "vip_daily_transfer_limit", value: 1000)
    Twilio::VerificationSender.client = sms_client
  end
  after { Twilio::VerificationSender.client = nil }

  def sign_in(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  context "when not signed in" do
    it "keeps the new transfer page private" do
      get new_transfer_path

      expect(response).to redirect_to(login_path)
    end
  end

  context "when signed in" do
    before { sign_in(sender) }

    it "shows the new transfer form" do
      get new_transfer_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Send Credits")
    end

    it "posts a small transfer straight away without texting a code" do
      post transfers_path, params: { transfer: { recipient_name: "Hena Patel", amount: 120 } }

      expect(Transfer.last.status).to eq("completed")
      expect(sender_wallet.reload.balance).to eq(1_880)
      expect(sms_client.messages).to be_empty
    end

    it "texts a code and waits when the amount reaches the threshold" do
      post transfers_path, params: { transfer: { recipient_name: "Hena Patel", amount: 400 } }

      transfer = Transfer.last
      expect(transfer.status).to eq("pending_verification")
      expect(sms_client.messages.size).to eq(1)
      expect(response).to redirect_to(verify_transfer_path(transfer))
      expect(sender_wallet.reload.balance).to eq(2_000)
    end

    it "sends a student with an unverified number to their profile" do
      sender.update!(phone_verified_at: nil)

      post transfers_path, params: { transfer: { recipient_name: "Hena Patel", amount: 400 } }

      expect(response).to redirect_to(new_phone_verification_path)
      expect(flash[:alert]).to eq("Verify a phone number before sending large transfers.")
      expect(sms_client.messages).to be_empty
    end

    it "leaves the transfer pending when the SMS provider fails" do
      def sms_client.deliver(to:, body:) = raise(StandardError, "HTTP 503 from Twilio")

      post transfers_path, params: { transfer: { recipient_name: "Hena Patel", amount: 400 } }

      expect(Transfer.last.status).to eq("pending_verification")
      expect(response.body).to include("We could not send your verification code. Please try again.")
      expect(sender_wallet.reload.balance).to eq(2_000)
    end

    it "rejects a transfer to somebody who is not in the tenant" do
      post transfers_path, params: { transfer: { recipient_name: "Nobody At All", amount: 120 } }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("We couldn&#39;t find that student. Search by name or NYU email and pick them from the list.")
      expect(Transfer.count).to eq(0)
    end

    it "finds a typed recipient in lowercase" do
      post transfers_path, params: { transfer: { recipient_name: "hena patel", amount: 20 } }

      expect(Transfer.last).to have_attributes(recipient: recipient, status: "completed")
    end

    it "finds a typed recipient by NYU email" do
      post transfers_path, params: { transfer: { recipient_name: "Hena@NYU.edu", amount: 20 } }

      expect(Transfer.last).to have_attributes(recipient: recipient, status: "completed")
    end

    it "asks the sender to pick from the list when two students share the typed name" do
      User.create!(name: "Hena Patel", email: "hena.two@nyu.edu", password: "password123", tenant: tenant)

      post transfers_path, params: { transfer: { recipient_name: "Hena Patel", amount: 20 } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("More than one student is named that. Search and pick the right one from the list.")
      expect(Transfer.count).to eq(0)
    end

    it "searches by NYU email" do
      get new_transfer_path, params: { query: "hena@nyu.edu" }

      expect(response.body).to include("Hena Patel")
      expect(response.body).not_to include("No NYU Pay users match")
    end

    it "rejects a transfer beyond the configured daily allowance" do
      sender.update!(tier: "free")
      SystemParameter.find_by!(key: "free_daily_transfer_limit").update!(value: 50)
      Transfer.create!(sender: sender, recipient: recipient, amount: 40, status: "completed")

      expect do
        post transfers_path, params: { transfer: { recipient_name: "Hena Patel", amount: 20 } }
      end.not_to change(Transfer, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Daily transfer limit of 50 credits reached")
    end
  end
end
