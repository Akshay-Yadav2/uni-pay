require "rails_helper"

RSpec.describe "Wallet page", type: :request do
  let(:user) { User.create!(email: "student@nyu.edu", password: "password123") }

  def sign_in(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  context "when not signed in" do
    it "redirects to the sign in page with an alert" do
      get wallet_path
      expect(response).to redirect_to(login_path)
      expect(flash[:alert]).to eq("Please sign in to view your wallet.")
    end
  end

  context "when signed in" do
    before { sign_in(user) }

    it "shows the student's balance" do
      Wallet.create!(user: user, balance: 1250)
      get wallet_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("1,250 credits")
    end

    it "creates an empty wallet the first time" do
      expect { get wallet_path }.to change(Wallet, :count).by(1)
      expect(response.body).to include("0 credits")
    end
  end
end
