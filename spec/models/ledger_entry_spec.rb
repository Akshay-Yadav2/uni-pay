require "rails_helper"

RSpec.describe LedgerEntry, type: :model do
  let(:wallet) { Wallet.create!(user: User.create!(email: "jk7425@nyu.edu", password: "password123")) }

  def entry(attributes = {})
    wallet.ledger_entries.build({ description: "Event: HackNYU check-in", amount: 50, entry_type: "event_credit" }.merge(attributes))
  end

  describe "validations" do
    it "is valid with a description, a non-zero amount and a known type" do
      expect(entry).to be_valid
    end

    it "needs a description" do
      expect(entry(description: "")).not_to be_valid
    end

    it "does not allow a zero amount" do
      expect(entry(amount: 0)).not_to be_valid
    end

    it "rejects an unknown entry type" do
      expect(entry(entry_type: "gift")).not_to be_valid
    end
  end

  describe "#display_date" do
    it "shows the day the entry was made, like Oct 20, 2026" do
      expect(entry(created_at: Time.zone.local(2026, 10, 20, 12)).display_date).to eq("Oct 20, 2026")
    end
  end
end
