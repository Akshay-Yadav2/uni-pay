require "rails_helper"

RSpec.describe "Resending an SMS code for a transfer", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon", sms_verification_threshold: 500) }
  let(:sender) do
    User.create!(email: "sender@nyu.edu", password: "password123", tenant: tenant,
                 phone_number: "+15550001234", phone_verified_at: Time.current)
  end
  let(:recipient) { User.create!(email: "recipient@nyu.edu", password: "password123", tenant: tenant) }
  let!(:sender_wallet) { Wallet.create!(user: sender, balance: 2_000) }
  let(:transfer) { Transfer.create!(sender: sender, recipient: recipient, amount: 750, status: "pending_verification") }
  let(:sms_client) do
    Class.new do
      attr_reader :messages

      def initialize = (@messages = [])

      def deliver(to:, body:)
        @messages << body
        Struct.new(:sid).new("SM#{@messages.size}")
      end
    end.new
  end

  before do
    Twilio::VerificationSender.client = sms_client
    Twilio::VerificationSender.new(transfer).call
    post login_path, params: { email: sender.email, password: "password123" }
  end

  after { Twilio::VerificationSender.client = nil }

  def code_in(message) = message[/\d{6}/]

  def age_last_code(by)
    transfer.reload.sms_verification.update!(created_at: by.ago)
  end

  it "texts a new code once a minute has passed" do
    age_last_code(2.minutes)

    post resend_verification_transfer_path(transfer)

    expect(response).to redirect_to(verify_transfer_path(transfer))
    expect(flash[:notice]).to eq("A new code was sent to ***-***-1234")
    expect(sms_client.messages.size).to eq(2)
  end

  it "accepts the new code and no longer the old one" do
    old_code = code_in(sms_client.messages.first)
    age_last_code(2.minutes)
    post resend_verification_transfer_path(transfer)
    new_code = code_in(sms_client.messages.last)

    patch verify_transfer_path(transfer), params: { code: old_code } unless old_code == new_code
    expect(transfer.reload.status).to eq("pending_verification")

    patch verify_transfer_path(transfer), params: { code: new_code }
    expect(transfer.reload.status).to eq("completed")
  end

  it "refuses a second code within a minute" do
    post resend_verification_transfer_path(transfer)

    expect(response).to redirect_to(verify_transfer_path(transfer))
    expect(flash[:alert]).to eq("Please wait a minute before asking for another code.")
    expect(sms_client.messages.size).to eq(1)
  end

  it "stops after three resends so fresh attempts cannot be farmed" do
    3.times do
      age_last_code(2.minutes)
      post resend_verification_transfer_path(transfer)
    end
    age_last_code(2.minutes)

    post resend_verification_transfer_path(transfer)

    expect(flash[:alert]).to eq("You have asked for too many codes for this transfer.")
    expect(sms_client.messages.size).to eq(4)
  end

  it "will not resend for a transfer that is no longer waiting" do
    transfer.update!(status: "cancelled")
    age_last_code(2.minutes)

    post resend_verification_transfer_path(transfer)

    expect(response).to redirect_to(wallet_path)
    expect(sms_client.messages.size).to eq(1)
  end

  it "does not let another student resend someone else's code" do
    other = User.create!(email: "other@nyu.edu", password: "password123", tenant: tenant)
    post login_path, params: { email: other.email, password: "password123" }
    age_last_code(2.minutes)

    post resend_verification_transfer_path(transfer)

    expect(sms_client.messages.size).to eq(1)
  end
end
