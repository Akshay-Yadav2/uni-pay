require "rails_helper"

RSpec.describe "SMS verification", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon", sms_verification_threshold: 500) }

  let(:sender) do
    User.create!(
      email: "sender@nyu.edu",
      password: "password123",
      tenant: tenant,
      phone_number: "+15550001234",
      phone_verified_at: Time.current
    )
  end

  let(:recipient) { User.create!(email: "recipient@nyu.edu", password: "password123", tenant: tenant) }
  let!(:sender_wallet) { Wallet.create!(user: sender, balance: 2_000) }
  let(:transfer) { Transfer.create!(sender: sender, recipient: recipient, amount: 750) }
  let!(:verification) { SmsVerification.issue_for(transfer, "123456") }

  def sign_in(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  context "when not signed in" do
    it "sends the visitor to the sign in page" do
      get verify_transfer_path(transfer)

      expect(response).to redirect_to(login_path)
    end
  end

  context "as the student who started the transfer" do
    before { sign_in(sender) }

    it "shows the masked phone number the code went to" do
      get verify_transfer_path(transfer)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("***-***-1234")
    end

    it "completes the transfer when the code is correct" do
      patch verify_transfer_path(transfer), params: { code: "123456" }

      expect(response).to redirect_to(wallet_path)
      expect(transfer.reload.status).to eq("completed")
    end

    it "keeps the transfer pending when the code is wrong" do
      patch verify_transfer_path(transfer), params: { code: "000000" }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("That code is not correct.")
      expect(transfer.reload.status).to eq("pending_verification")
    end

    it "cancels the transfer after three wrong codes" do
      3.times { patch verify_transfer_path(transfer), params: { code: "000000" } }

      expect(transfer.reload.status).to eq("cancelled")
      expect(flash[:alert]).to eq("This transfer has been cancelled for your security.")
    end
  end

  context "when Twilio Verify checks the code and is down" do
    let!(:verification) { SmsVerification.issue_for_provider(transfer, "VE123") }
    let(:down_client) do
      Class.new do
        def check_code(**) = raise(Twilio::VerifyClient::DeliveryError, "HTTP 503")
      end.new
    end

    before do
      Twilio::VerificationSender.client = down_client
      sign_in(sender)
    end

    after { Twilio::VerificationSender.client = nil }

    it "asks the student to try again without spending an attempt or completing the transfer" do
      patch verify_transfer_path(transfer), params: { code: "123456" }

      expect(response).to have_http_status(:service_unavailable)
      expect(response.body).to include("We could not check your code right now. Please try again.")
      expect(transfer.reload.status).to eq("pending_verification")
      expect(verification.reload.attempts).to eq(0)
    end
  end

  context "as a different student" do
    let(:intruder) { User.create!(email: "intruder@nyu.edu", password: "password123", tenant: tenant) }

    before { sign_in(intruder) }

    it "does not expose somebody else's transfer" do
      get verify_transfer_path(transfer)

      expect(response).not_to have_http_status(:ok)
      expect(response.body).not_to include("***-***-1234")
    end
  end
end
