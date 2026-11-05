require "rails_helper"

RSpec.describe "Event check-ins", type: :request do
  let(:student) { User.create!(email: "student@nyu.edu", password: "password123") }
  let!(:wallet) { Wallet.create!(user: student, balance: 100) }
  let(:event) do
    Event.create!(title: "HackNYU", event_date: 1.hour.ago, credit_amount: 25, checkin_closes_at: 2.hours.from_now)
  end

  def sign_in
    post login_path, params: { email: student.email, password: "password123" }
  end

  describe "GET /checkin/:token" do
    it "sends guests to the login page" do
      get checkin_path(event.checkin_token)
      expect(response).to redirect_to(login_path)
      expect(flash[:alert]).to eq("Please sign in to claim event credits.")
    end

    it "shows the event and what it is worth" do
      sign_in
      get checkin_path(event.checkin_token)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("HackNYU", "Worth 25 credits", "Claim credits")
    end

    it "returns 404 with a message for an unknown code" do
      sign_in
      get checkin_path("not-a-real-code")
      expect(response).to have_http_status(:not_found)
      expect(response.body).to include("This QR code is not valid.")
    end
  end

  describe "POST /checkin/:token" do
    before { sign_in }

    it "gives the student the event credits once" do
      expect { post checkin_path(event.checkin_token) }
        .to change { wallet.reload.balance }.by(25)
        .and change(EventCheckin, :count).by(1)

      follow_redirect!
      expect(response.body).to include("You earned 25 credits for HackNYU!")
    end

    it "does not pay out a second time" do
      post checkin_path(event.checkin_token)

      expect { post checkin_path(event.checkin_token) }.not_to change { wallet.reload.balance }
      follow_redirect!
      expect(response.body).to include("You already checked in to HackNYU.")
    end

    it "does not pay out after check-in has closed" do
      event.update!(checkin_closes_at: 1.minute.ago)

      expect { post checkin_path(event.checkin_token) }.not_to change { wallet.reload.balance }
      follow_redirect!
      expect(response.body).to include("Check-in for HackNYU is closed.")
    end
  end
end
