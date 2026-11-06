require "rails_helper"

RSpec.describe TransactionHistory do
  let(:wallet) { Wallet.create!(user: User.create!(email: "jk7425@nyu.edu", password: "password123")) }

  def add_entries(count)
    count.times { |i| wallet.ledger_entries.create!(description: "Entry #{i + 1}", amount: 10, entry_type: "event_credit", created_at: (count - i).hours.ago) }
  end

  it "returns at most 25 entries, newest first" do
    add_entries(30)

    entries = described_class.new(wallet).entries

    expect(entries.size).to eq(25)
    expect(entries.first.description).to eq("Entry 30")
  end

  it "has a next page but no previous page on page 1 of 30 entries" do
    add_entries(30)
    history = described_class.new(wallet, page: 1)

    expect(history.next_page).to eq(2)
    expect(history.previous_page).to be_nil
  end

  it "has no next page when the entries fit on one page" do
    add_entries(25)

    expect(described_class.new(wallet).next_page).to be_nil
  end

  it "treats a missing or bad page number as page 1" do
    expect(described_class.new(wallet, page: nil).page).to eq(1)
    expect(described_class.new(wallet, page: "-3").page).to eq(1)
  end

  it "knows whether the wallet has any entries at all, whatever the filter" do
    add_entries(1)

    expect(described_class.new(wallet, filter: "sent").any_entries?).to be(true)
  end
end
