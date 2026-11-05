require "rails_helper"

RSpec.describe TransferReversal do
  let(:akshay) { User.create!(name: "Akshay Yadav", email: "ay3417@nyu.edu", password: "password123", tier: "vip") }
  let(:maya) { User.create!(name: "Maya Rao", email: "mr1234@nyu.edu", password: "password123") }
  let(:admin) { User.create!(name: "Ada Admin", email: "admin@nyu.edu", password: "password123", role: "admin") }
  let(:transfer) { Transfer.create!(sender: akshay, recipient: maya, amount: 25, status: "completed", reference: "T-1001") }
  let!(:dispute) { Dispute.create!(transfer: transfer, opened_by: akshay, reason: "Sent to the wrong person") }

  before do
    akshay.create_wallet!(balance: 200)
    maya.create_wallet!(balance: 50)
  end

  def reverse(note: "Wrong recipient")
    TransferReversal.new(dispute, admin: admin, note: note, ip_address: "10.0.0.9")
  end

  it "moves the credits back to the sender" do
    expect(reverse.call).to be(true)
    expect(akshay.wallet.reload.balance).to eq(225)
    expect(maya.wallet.reload.balance).to eq(25)
  end

  it "records a ledger entry on both wallets" do
    reverse.call
    expect(akshay.wallet.ledger_entries.last).to have_attributes(amount: 25, entry_type: "reversal")
    expect(maya.wallet.ledger_entries.last).to have_attributes(amount: -25, entry_type: "reversal")
  end

  it "marks the transfer reversed and the dispute resolved" do
    reverse.call
    expect(transfer.reload.status).to eq("reversed")
    expect(dispute.reload).to have_attributes(status: "resolved", resolution_note: "Wrong recipient", resolved_by: admin)
  end

  it "writes a transaction.reversal audit entry for the admin" do
    reverse.call
    entry = AuditLog.find_by!(event: "transaction.reversal")
    expect(entry).to have_attributes(user: admin, record_type: "Transfer", record_id: transfer.id, ip_address: "10.0.0.9")
    expect(entry.audited_changes).to eq("status" => %w[completed reversed])
  end

  it "does nothing when the recipient no longer has the credits" do
    maya.wallet.update!(balance: 10)
    reversal = reverse
    expect(reversal.call).to be(false)
    expect(reversal.error).to eq("Recipient balance is too low to reverse this transfer")
    expect(akshay.wallet.reload.balance).to eq(200)
    expect(maya.wallet.reload.balance).to eq(10)
    expect(transfer.reload.status).to eq("completed")
    expect(dispute.reload.status).to eq("open")
    expect(AuditLog.where(event: "transaction.reversal")).to be_empty
  end

  it "needs a resolution note" do
    reversal = reverse(note: "")
    expect(reversal.call).to be(false)
    expect(reversal.error).to eq("Resolution note can't be blank")
    expect(transfer.reload.status).to eq("completed")
  end

  it "cannot reverse the same transfer twice" do
    reverse.call
    second = TransferReversal.new(dispute.reload, admin: admin, note: "Again", ip_address: "10.0.0.9")
    expect(second.call).to be(false)
    expect(second.error).to eq("This transfer was already reversed")
    expect(akshay.wallet.reload.balance).to eq(225)
  end
end
