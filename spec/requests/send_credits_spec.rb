require "rails_helper"

RSpec.describe "Send credits", type: :request do
  let(:sender) { User.create!(name: "Jayant Katiyar", email: "jk7425@nyu.edu", password: "password123", tier: "vip") }
  let!(:sender_wallet) { Wallet.create!(user: sender, balance: 600) }
  let!(:recipient) { User.create!(name: "Abhigam Shah", email: "as23662@nyu.edu", password: "password123") }

  before { post login_path, params: { email: sender.email, password: "password123" } }

  def send_credits(amount, to: recipient)
    post transfers_path, params: { transfer: { recipient_id: to.id, amount: amount } }
  end

  describe "searching for a recipient" do
    it "lists matching users to choose from" do
      get new_transfer_path, params: { query: "Abhigam" }

      expect(response.body).to include("recipient-search-results", "Abhigam Shah")
    end

    it "says so when nobody matches" do
      get new_transfer_path, params: { query: "Nobody" }

      expect(response.body).to include("No NYU Pay users match")
    end
  end

  describe "sending to a chosen recipient" do
    it "moves the credits and confirms the amount and the recipient" do
      send_credits(50)
      follow_redirect!

      expect(response.body).to include("Sent 50 credits to Abhigam Shah")
      expect(sender_wallet.reload.balance).to eq(550)
      expect(recipient.reload.wallet.balance).to eq(50)
    end

    it "will not send to a user from another school" do
      outsider = User.create!(name: "Abhi Other", email: "abhi@other.edu", password: "password123",
                              tenant: Tenant.create!(name: "Other School"))

      send_credits(50, to: outsider)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(Transfer.count).to eq(0)
    end
  end
end
