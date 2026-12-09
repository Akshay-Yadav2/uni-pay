require "rails_helper"

RSpec.describe Dispute, type: :model do
  let(:akshay) { User.create!(name: "Akshay Yadav", email: "ay3417@nyu.edu", password: "password123", tier: "vip") }
  let(:maya) { User.create!(name: "Maya Rao", email: "mr1234@nyu.edu", password: "password123") }
  let(:fred) { User.create!(name: "Free Fred", email: "ff9999@nyu.edu", password: "password123") }
  let(:admin) { User.create!(name: "Ada Admin", email: "admin@nyu.edu", password: "password123", role: "admin") }
  let(:transfer) { Transfer.create!(sender: akshay, recipient: maya, amount: 25, status: "completed", reference: "T-1001") }

  def open_dispute(by: akshay, reason: "Sent to the wrong person", on: transfer)
    Dispute.new(transfer: on, opened_by: by, reason: reason)
  end

  describe "validations" do
    it "lets the sender open a dispute" do
      expect(open_dispute).to be_valid
    end

    it "lets the recipient open a dispute" do
      expect(open_dispute(by: maya)).to be_valid
    end

    it "starts out open" do
      expect(open_dispute.status).to eq("open")
    end

    it "needs a reason" do
      dispute = open_dispute(reason: "")
      expect(dispute).not_to be_valid
      expect(dispute.errors.full_messages).to include("Reason can't be blank")
    end

    it "only lets the sender or recipient dispute" do
      dispute = open_dispute(by: fred)
      expect(dispute).not_to be_valid
      expect(dispute.errors.full_messages).to include("You can only dispute your own transfers")
    end

    it "only allows one open dispute per transfer" do
      open_dispute.save!
      dispute = open_dispute(by: maya, reason: "Asking again")
      expect(dispute).not_to be_valid
      expect(dispute.errors.full_messages).to include("This transfer already has an open dispute")
    end

    it "allows a new dispute once the old one was rejected" do
      open_dispute.tap(&:save!).reject!(admin: admin, note: "Recipient was right")
      expect(open_dispute(reason: "New information")).to be_valid
    end

    it "only allows disputes on completed transfers" do
      pending_transfer = Transfer.create!(sender: akshay, recipient: maya, amount: 5)
      dispute = open_dispute(on: pending_transfer)
      expect(dispute).not_to be_valid
      expect(dispute.errors.full_messages).to include("Only completed transfers can be disputed")
    end
  end

  describe "#reject!" do
    let!(:dispute) { open_dispute.tap(&:save!) }

    it "closes the dispute with the admin's note and moves no credits" do
      expect(dispute.reject!(admin: admin, note: "The recipient was correct")).to be(true)
      expect(dispute.reload).to have_attributes(status: "rejected", resolution_note: "The recipient was correct",
                                                resolved_by: admin)
      expect(dispute.resolved_at).to be_present
      expect(transfer.reload.status).to eq("completed")
    end

    it "needs a resolution note" do
      expect(dispute.reject!(admin: admin, note: " ")).to be(false)
      expect(dispute.errors.full_messages).to include("Resolution note can't be blank")
      expect(dispute.reload.status).to eq("open")
    end
  end

  describe ".awaiting_review" do
    it "lists only open disputes, oldest first" do
      first = open_dispute.tap(&:save!)
      other = Transfer.create!(sender: maya, recipient: akshay, amount: 10, status: "completed")
      second = open_dispute(by: maya, on: other).tap(&:save!)
      first.reject!(admin: admin, note: "No")
      expect(Dispute.awaiting_review).to eq([ second ])
    end
  end

  describe ".decided" do
    it "lists reversed and rejected disputes, newest decision first, and leaves open ones out" do
      older = open_dispute.tap(&:save!)
      older.update!(status: "resolved", resolution_note: "Wrong recipient", resolved_by: admin, resolved_at: 2.days.ago)
      newer = open_dispute.tap(&:save!)
      newer.update!(status: "rejected", resolution_note: "Fine as sent", resolved_by: admin, resolved_at: 1.hour.ago)
      open_dispute.save!

      expect(Dispute.decided).to eq([ newer, older ])
    end
  end
end
