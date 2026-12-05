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

  describe ".of_type" do
    before do
      entry(description: "Sent to Abhigam Shah", amount: -20, entry_type: "transfer_out").save!
      entry(description: "Received from Fiona Free", amount: 30, entry_type: "transfer_in").save!
      entry(description: "Event: HackNYU check-in").save!
    end

    def descriptions(filter)
      wallet.ledger_entries.of_type(filter).pluck(:description)
    end

    it "keeps only sent credits for Sent" do
      expect(descriptions("sent")).to eq([ "Sent to Abhigam Shah" ])
    end

    it "keeps only received credits for Received" do
      expect(descriptions("received")).to eq([ "Received from Fiona Free" ])
    end

    it "counts money added by card as Received" do
      entry(description: "Added money by card ($10)", amount: 100, entry_type: "card_top_up").save!

      expect(descriptions("received")).to contain_exactly("Received from Fiona Free", "Added money by card ($10)")
    end

    it "keeps only event credits for Event credits" do
      expect(descriptions("event_credit")).to eq([ "Event: HackNYU check-in" ])
    end

    it "keeps everything when no filter or an unknown filter is given" do
      expect(descriptions(nil).size).to eq(3)
      expect(descriptions("bogus").size).to eq(3)
    end
  end
end
