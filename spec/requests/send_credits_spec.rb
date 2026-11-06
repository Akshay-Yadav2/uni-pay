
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
      outsider = User.create!(
        name: "Abhi Other",
        email: "abhi.other@nyu.edu",
        password: "password123",
        tenant: Tenant.create!(name: "Other School")
      )

      send_credits(50, to: outsider)

      expect(response).to have_http_status(:unprocessable_content)
      expect(Transfer.count).to eq(0)
    end
  end

  describe "the daily limit" do
    let(:free_sender) { User.create!(name: "Fiona Free", email: "ff1000@nyu.edu", password: "password123") }

    before do
      Wallet.create!(user: free_sender, balance: 120)
      Transfer.create!(sender: free_sender, recipient: recipient, amount: 40, status: "completed")
      post login_path, params: { email: free_sender.email, password: "password123" }
    end

    it "rejects a send that would pass the limit and leaves both balances alone" do
      send_credits(20)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Daily transfer limit of 50 credits reached")
      expect(free_sender.wallet.reload.balance).to eq(120)
      expect(recipient.reload.wallet).to be_nil
    end

    it "does not save the rejected transfer" do
      expect { send_credits(20) }.not_to change(Transfer, :count)
    end

    it "counts a transfer still waiting for SMS verification toward today's total" do
      Transfer.create!(sender: free_sender, recipient: recipient, amount: 10, status: "pending_verification")

      send_credits(5)

      expect(response.body).to include("Daily transfer limit of 50 credits reached")
    end
  end
end
