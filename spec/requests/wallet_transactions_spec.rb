require "rails_helper"

RSpec.describe "Wallet recent transactions", type: :request do
  let(:user) { User.create!(email: "student@nyu.edu", password: "password123") }
  let!(:wallet) { Wallet.create!(user: user, balance: 300) }

  before { post login_path, params: { email: user.email, password: "password123" } }

  it "lists recent transactions newest first with signed amounts" do
    wallet.ledger_entries.create!(amount: 50, description: "Event: HackNYU check-in",
                                  entry_type: "event_credit", created_at: 2.days.ago)
    wallet.ledger_entries.create!(amount: -20, description: "Marketplace: NYU hoodie",
                                  entry_type: "redemption", created_at: 1.day.ago)

    get wallet_path

    expect(response.body).to include("Recent transactions")
    expect(response.body).to include("+50", "-20")
    expect(response.body.index("Marketplace: NYU hoodie")).to be < response.body.index("Event: HackNYU check-in")
  end

  it "says so when there are no transactions yet" do
    get wallet_path
    expect(response.body).to include("No transactions yet.")
  end

  it "shows only 10 transactions and links to the full history when there are more" do
    11.times do |i|
      wallet.ledger_entries.create!(amount: 5, description: "Check-in #{i}", entry_type: "event_credit")
    end

    get wallet_path

    expect(response.body.scan("<tr class=\"ledger-entry\"").size).to eq(10)
    expect(response.body).to include("View full history")
  end

  it "does not link to the full history with 10 or fewer transactions" do
    wallet.ledger_entries.create!(amount: 5, description: "Check-in", entry_type: "event_credit")
    get wallet_path
    expect(response.body).not_to include("View full history")
  end

  it "replaces the remaining allowance with a message once the daily limit is reached" do
    wallet.ledger_entries.create!(amount: -50, description: "PayDrop", entry_type: "transfer_out")

    get wallet_path

    expect(response.body).to include("You have reached today&#39;s transfer limit.")
    expect(response.body).not_to include("credits left to send today")
  end
end
