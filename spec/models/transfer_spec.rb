require "rails_helper"

RSpec.describe Transfer, type: :model do
  let(:tenant) { Tenant.create!(name: "NYU Tandon", sms_verification_threshold: 500) }
  let(:sender) { User.create!(email: "sender@nyu.edu", password: "password123", tenant: tenant) }
  let(:recipient) { User.create!(email: "recipient@nyu.edu", password: "password123", tenant: tenant) }

  def build_transfer(attrs = {})
    Transfer.new({ sender: sender, recipient: recipient, amount: 750 }.merge(attrs))
  end

  describe "validations" do
    it "is valid with a sender, a recipient and a positive amount" do
      expect(build_transfer).to be_valid
    end

    it "requires an amount" do
      expect(build_transfer(amount: nil)).not_to be_valid
    end

    it "rejects a zero or negative amount" do
      expect(build_transfer(amount: 0)).not_to be_valid
      expect(build_transfer(amount: -10)).not_to be_valid
    end

    it "rejects a status outside the known set" do
      expect(build_transfer(status: "teleported")).not_to be_valid
    end

    it "refuses a transfer the sender addressed to themselves" do
      expect(build_transfer(recipient: sender)).not_to be_valid
    end
  end

  describe "associations" do
    it "belongs to a sender and a recipient" do
      transfer = build_transfer
      expect(transfer.sender).to eq(sender)
      expect(transfer.recipient).to eq(recipient)
    end

    it "starts out awaiting verification" do
      expect(build_transfer.status).to eq("pending_verification")
    end
  end

  describe "#requires_sms_verification?" do
    it "requires verification above the tenant threshold" do
      expect(build_transfer(amount: 750)).to be_requires_sms_verification
    end

    it "requires verification exactly at the tenant threshold" do
      expect(build_transfer(amount: 500)).to be_requires_sms_verification
    end

    it "lets a transfer below the threshold through untouched" do
      expect(build_transfer(amount: 120)).not_to be_requires_sms_verification
    end

    it "never requires verification when the tenant has set no threshold" do
      tenant.update!(sms_verification_threshold: nil)

      expect(build_transfer(amount: 5_000)).not_to be_requires_sms_verification
    end
  end

  describe "#complete!" do
    let!(:sender_wallet) { Wallet.create!(user: sender, balance: 2_000) }

    it "moves the credits from the sender to the recipient" do
      recipient_wallet = Wallet.create!(user: recipient, balance: 0)

      build_transfer(amount: 750).tap(&:save!).complete!

      expect(sender_wallet.reload.balance).to eq(1_250)
      expect(recipient_wallet.reload.balance).to eq(750)
    end

    it "records a ledger entry on both sides of the transfer" do
      Wallet.create!(user: recipient, balance: 0)

      build_transfer(amount: 750).tap(&:save!).complete!

      expect(sender_wallet.ledger_entries.transfers_out.sum(:amount)).to eq(-750)
      expect(recipient.wallet.ledger_entries.where(entry_type: "transfer_in").sum(:amount)).to eq(750)
    end

    it "opens a wallet for a recipient who does not have one yet" do
      transfer = build_transfer(amount: 300)
      transfer.save!

      expect { transfer.complete! }.to change(Wallet, :count).by(1)
      expect(recipient.reload.wallet.balance).to eq(300)
    end

    it "marks the transfer completed" do
      Wallet.create!(user: recipient, balance: 0)
      transfer = build_transfer(amount: 300).tap(&:save!)

      transfer.complete!

      expect(transfer.status).to eq("completed")
    end
  end

  describe "#complete! when the sender cannot cover it" do
    it "refuses to overdraw the sender and leaves the transfer pending" do
      Wallet.create!(user: sender, balance: 100)
      transfer = build_transfer(amount: 750).tap(&:save!)

      expect(transfer.complete!).to be(false)
      expect(sender.wallet.reload.balance).to eq(100)
      expect(transfer.reload.status).to eq("pending_verification")
    end

    it "treats a sender with no wallet at all as having nothing to send" do
      transfer = build_transfer(amount: 750).tap(&:save!)

      expect(transfer.complete!).to be(false)
      expect(transfer.reload.status).to eq("pending_verification")
    end
  end

  describe "reference" do
    it "gets a T- reference when none is given" do
      expect(build_transfer.tap(&:save!).reference).to match(/\AT-[0-9A-F]{8}\z/)
    end

    it "keeps a reference that was given" do
      expect(build_transfer(reference: "T-1001").tap(&:save!).reference).to eq("T-1001")
    end

    it "must be unique" do
      build_transfer(reference: "T-1001").save!
      expect(build_transfer(reference: "T-1001")).not_to be_valid
    end
  end

  describe "#reversed?" do
    it "is true once an admin has reversed the transfer" do
      expect(build_transfer(status: "reversed")).to be_reversed
      expect(build_transfer(status: "completed")).not_to be_reversed
    end
  end
end
