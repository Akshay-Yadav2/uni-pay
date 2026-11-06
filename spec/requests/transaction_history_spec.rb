require "rails_helper"

RSpec.describe "Transaction history", type: :request do
  let(:user) { User.create!(name: "Jayant Katiyar", email: "jk7425@nyu.edu", password: "password123") }

  def sign_in(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  context "when not signed in" do
    it "sends the visitor to the sign in page" do
      get wallet_transactions_path

      expect(response).to redirect_to(login_path)
      expect(flash[:alert]).to eq("Please sign in to view your transaction history.")
    end
  end
end
