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

  describe "#credit!" do
    it "adds credits to the balance and records an event credit in the ledger" do
      entry = wallet.credit!(25, description: "Event: HackNYU check-in")

      expect(wallet.reload.balance).to eq(1275)
      expect(entry).to be_persisted
      expect(entry).to have_attributes(amount: 25, entry_type: "event_credit",
                                       description: "Event: HackNYU check-in")
    end

    it "rejects zero or negative amounts without changing anything" do
      expect { wallet.credit!(0, description: "Nothing") }.to raise_error(ArgumentError)
      expect { wallet.credit!(-5, description: "Sneaky") }.to raise_error(ArgumentError)
      expect(wallet.reload.balance).to eq(1250)
      expect(wallet.ledger_entries).to be_empty
    end

    it "does not change the balance if the ledger entry is invalid" do
      expect { wallet.credit!(25, description: "") }.to raise_error(ActiveRecord::RecordInvalid)
      expect(wallet.reload.balance).to eq(1250)
    end
  end

  describe ".for_tenant" do
    it "only returns wallets of users in that tenant" do
      tandon = Tenant.create!(name: "NYU Tandon")
      stern = Tenant.create!(name: "NYU Stern")
      ana = User.create!(email: "ana@nyu.edu", password: "password123", tenant: tandon)
      ben = User.create!(email: "ben@nyu.edu", password: "password123", tenant: stern)
      ana_wallet = Wallet.create!(user: ana, balance: 120)
      Wallet.create!(user: ben, balance: 75)

      expect(Wallet.for_tenant(tandon)).to contain_exactly(ana_wallet)
    end

    it "returns nothing when there is no tenant" do
      Wallet.create!(user: user, balance: 10)
      expect(Wallet.for_tenant(nil)).to be_empty
    end
  end

  describe ".campus_directory" do
    it "lists the tenant's wallets sorted by student name" do
      tandon = Tenant.create!(name: "NYU Tandon")
      zoe = Wallet.create!(user: User.create!(name: "Zoe", email: "zoe@nyu.edu", password: "password123", tenant: tandon), balance: 5)
      amy = Wallet.create!(user: User.create!(name: "Amy", email: "amy@nyu.edu", password: "password123", tenant: tandon), balance: 9)
      Wallet.create!(user: User.create!(name: "Bob", email: "bob@nyu.edu", password: "password123",
                                        tenant: Tenant.create!(name: "NYU Stern")), balance: 1)

      expect(Wallet.campus_directory(tandon).to_a).to eq([ amy, zoe ])
    end
  end
end
