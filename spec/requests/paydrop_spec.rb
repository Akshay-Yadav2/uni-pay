require "rails_helper"

RSpec.describe "PayDrop", type: :request do
  let(:origin_lat) { 40.729513 }
  let(:origin_lng) { -73.996461 }

  let(:akshay) { User.create!(name: "Akshay Yadav", email: "ay3417@nyu.edu", password: "password123", tier: "vip") }
  let(:maya) { User.create!(name: "Maya Rao", email: "mr1234@nyu.edu", password: "password123") }
  let(:fred) { User.create!(name: "Free Fred", email: "ff9999@nyu.edu", password: "password123") }

  before do
    akshay.create_wallet!(balance: 200)
    maya.create_wallet!(balance: 50)
    fred.create_wallet!(balance: 100)
    PaydropPresence.create!(user: akshay, latitude: origin_lat, longitude: origin_lng, last_seen_at: Time.current)
    PaydropPresence.create!(user: maya, latitude: origin_lat + 0.00009, longitude: origin_lng, last_seen_at: Time.current)
  end

  def sign_in_as(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  def start_paydrop(amount, recipient: maya)
    post paydrop_requests_path, params: { paydrop_request: { recipient_id: recipient.id, amount: amount } }
  end

  describe "GET /paydrop" do
    it "sends signed out visitors to the login page" do
      get paydrop_path
      expect(response).to redirect_to(login_path)
    end

    it "shows a VIP the users nearby" do
      sign_in_as(akshay)
      get paydrop_path
      expect(response.body).to include('id="paydrop-nearby"', "Maya Rao")
    end

    it "shows a Free student the VIP-only message instead of the nearby list" do
      sign_in_as(fred)
      get paydrop_path
      expect(response.body).to include("PayDrop is available to NYU Violet VIP members only", "Upgrade to VIP")
      expect(response.body).not_to include('id="paydrop-nearby"')
    end

    it "shows the recipient the code of a PayDrop waiting for them" do
      paydrop = PaydropRequest.create!(sender: akshay, recipient: maya, amount: 25)
      sign_in_as(maya)
      get paydrop_path
      expect(response.body).to include(%(id="paydrop-code">#{paydrop.code}<))
    end
  end

  describe "PATCH /paydrop/location" do
    it "stores the user's last reported position" do
      sign_in_as(fred)
      patch location_paydrop_path, params: { latitude: "40.7", longitude: "-73.9" }
      expect(response).to have_http_status(:no_content)
      expect(fred.reload.paydrop_presence).to have_attributes(latitude: 40.7, longitude: -73.9)
    end

    it "rejects coordinates that are out of range" do
      sign_in_as(fred)
      patch location_paydrop_path, params: { latitude: "200", longitude: "0" }
      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "POST /paydrop_requests" do
    it "creates a pending request and shows the waiting page" do
      sign_in_as(akshay)
      expect { start_paydrop(25) }.to change(PaydropRequest, :count).by(1)
      follow_redirect!
      expect(response.body).to include("Waiting for Maya Rao to confirm")
      expect(akshay.wallet.reload.balance).to eq(200)
    end

    it "rejects an amount above the balance without creating a request" do
      sign_in_as(akshay)
      expect { start_paydrop(250) }.not_to change(PaydropRequest, :count)
      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("Insufficient balance")
    end

    it "does not let a Free student send" do
      sign_in_as(fred)
      expect { start_paydrop(5) }.not_to change(PaydropRequest, :count)
      expect(response).to redirect_to(paydrop_path)
    end

    it "only sends to users who are nearby" do
      far = User.create!(name: "Far Away", email: "fa1111@nyu.edu", password: "password123")
      far.create_wallet!(balance: 0)
      sign_in_as(akshay)
      expect { start_paydrop(5, recipient: far) }.not_to change(PaydropRequest, :count)
      expect(response.body).to include("is no longer nearby")
    end
  end

  describe "POST /paydrop_requests/:id/confirm" do
    let!(:paydrop) { PaydropRequest.create!(sender: akshay, recipient: maya, amount: 25) }

    before { sign_in_as(akshay) }

    it "completes the transfer with the right code" do
      post confirm_paydrop_request_path(paydrop), params: { code: paydrop.code }
      follow_redirect!
      expect(response.body).to include("Sent 25 credits to Maya Rao", "Platform fee: 0 credits")
      expect(maya.wallet.reload.balance).to eq(75)
    end

    it "says the code is wrong and moves nothing" do
      post confirm_paydrop_request_path(paydrop), params: { code: "000000" }
      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("Incorrect PayDrop code")
      expect(maya.wallet.reload.balance).to eq(50)
    end

    it "says when the request has expired" do
      travel 3.minutes do
        post confirm_paydrop_request_path(paydrop), params: { code: paydrop.code }
      end
      expect(response.body).to include("This PayDrop request has expired")
    end

    it "does not let anyone but the sender see or confirm the request" do
      sign_in_as(maya)
      post confirm_paydrop_request_path(paydrop), params: { code: paydrop.code }
      expect(response).to have_http_status(:not_found)
      expect(maya.wallet.reload.balance).to eq(50)
    end
  end

  describe "PayDrops over 100 credits" do
    let(:sms_client) do
      Class.new do
        def deliver(to:, body:) = Struct.new(:sid).new("SM123")
      end.new
    end

    before do
      Twilio::VerificationSender.client = sms_client
      akshay.update!(phone_number: "+15550001234", phone_verified_at: Time.current)
      sign_in_as(akshay)
    end

    after { Twilio::VerificationSender.client = nil }

    it "sends the sender to the SMS check after the recipient's code" do
      paydrop = PaydropRequest.create!(sender: akshay, recipient: maya, amount: 150)
      post confirm_paydrop_request_path(paydrop), params: { code: paydrop.code }

      expect(response).to redirect_to(verify_transfer_path(paydrop.reload.transfer))
      expect(flash[:notice]).to eq("Code sent to ***-***-1234")
    end

    it "points back to the SMS step if the recipient's code is sent again" do
      paydrop = PaydropRequest.create!(sender: akshay, recipient: maya, amount: 150)
      2.times { post confirm_paydrop_request_path(paydrop), params: { code: paydrop.code } }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("This PayDrop is waiting for the SMS code sent to your phone", "Enter SMS code")
    end

    it "explains when the SMS could not be sent" do
      def sms_client.deliver(**) = raise(StandardError, "HTTP 503 from Twilio")
      paydrop = PaydropRequest.create!(sender: akshay, recipient: maya, amount: 150)
      post confirm_paydrop_request_path(paydrop), params: { code: paydrop.code }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("We could not send your verification code. Please try again.")
    end
  end
end
