require "rails_helper"

RSpec.describe Wallet, type: :model do
  let(:user) { User.create!(email: "wallet-owner@nyu.edu", password: "password123") }
  let(:wallet) { Wallet.create!(user: user, balance: 1250) }

  describe "validations" do
    it "belongs to a user" do
      expect(Wallet.new(balance: 0)).not_to be_valid
    end

    it "does not allow a negative balance" do
      wallet.balance = -1
      expect(wallet).not_to be_valid
    end

    it "only allows one wallet per user" do
      wallet
      expect(Wallet.new(user: user, balance: 0)).not_to be_valid
    end
  end

  describe "#formatted_balance" do
    it "adds thousands separators" do
      expect(wallet.formatted_balance).to eq("1,250 credits")
    end

    it "shows a zero balance" do
      wallet.balance = 0
      expect(wallet.formatted_balance).to eq("0 credits")
      expect(wallet).to be_empty
    end
  end

  describe "daily transfer allowance" do
    it "gives free users a 50 credit limit and vip users 500" do
      expect(wallet.daily_transfer_limit).to eq(50)
      user.update!(tier: "vip")
      expect(wallet.daily_transfer_limit).to eq(500)
    end

    it "subtracts credits already sent today" do
      wallet.ledger_entries.create!(amount: -20, description: "PayDrop", entry_type: "transfer_out")
      expect(wallet.remaining_daily_allowance).to eq(30)
    end

    it "ignores transfers from earlier days" do
      wallet.ledger_entries.create!(amount: -50, description: "Old PayDrop", entry_type: "transfer_out",
                                    created_at: 2.days.ago)
      expect(wallet.remaining_daily_allowance).to eq(50)
    end

    it "never goes below zero and reports the limit as reached" do
      wallet.ledger_entries.create!(amount: -80, description: "PayDrop", entry_type: "transfer_out")
      expect(wallet.remaining_daily_allowance).to eq(0)
      expect(wallet).to be_daily_limit_reached
    end
  end

  describe "#recent_entries" do
    it "returns at most 10 entries, newest first" do
      12.times do |i|
        wallet.ledger_entries.create!(amount: 5, description: "Check-in #{i}", entry_type: "event_credit",
                                      created_at: (12 - i).hours.ago)
      end
      entries = wallet.recent_entries
      expect(entries.size).to eq(10)
      expect(entries.first.description).to eq("Check-in 11")
    end
  end
end
