require "rails_helper"

RSpec.describe Transfer, type: :model do
  let(:tenant) { Tenant.create!(name: "NYU Tandon", sms_verification_threshold: 500) }
  # VIP so the platform fee stays out of the balance maths in these examples.
  let(:sender) { User.create!(email: "sender@nyu.edu", password: "password123", tenant: tenant, tier: "vip") }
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

  describe "platform fee" do
    let(:free_sender) { User.create!(email: "ff1000@nyu.edu", password: "password123", tier: "free") }
    let(:vip_sender) { User.create!(email: "jk7425@nyu.edu", password: "password123", tier: "vip") }

    def saved_transfer(sender, amount, channel: "standard")
      Transfer.create!(sender: sender, recipient: recipient, amount: amount, channel: channel)
    end

    it "charges a Free sender 2% of the amount" do
      expect(saved_transfer(free_sender, 50).fee).to eq(1)
    end

    it "rounds a part-credit fee up to the next whole credit" do
      expect(saved_transfer(free_sender, 20).fee).to eq(1)
      expect(saved_transfer(free_sender, 120).fee).to eq(3)
    end

    it "never charges a VIP sender" do
      expect(saved_transfer(vip_sender, 100).fee).to eq(0)
    end

    it "does not charge on PayDrop transfers" do
      expect(saved_transfer(free_sender, 50, channel: "paydrop").fee).to eq(0)
    end

    it "takes the amount plus the fee from the sender and records the fee in the wallet" do
      sender_wallet = Wallet.create!(user: free_sender, balance: 100)

      saved_transfer(free_sender, 50).complete!

      expect(sender_wallet.reload.balance).to eq(49)
      expect(recipient.wallet.balance).to eq(50)
      expect(sender_wallet.ledger_entries.find_by(entry_type: "platform_fee")).to have_attributes(description: "Platform fee", amount: -1)
    end

    it "refuses a send the sender can cover without the fee but not with it" do
      Wallet.create!(user: free_sender, balance: 50)
      transfer = saved_transfer(free_sender, 50)

      expect(transfer.complete!).to be(false)
      expect(free_sender.wallet.reload.balance).to eq(50)
    end
  end

  describe "daily transfer limit" do
    let(:free_sender) { User.create!(email: "ff1000@nyu.edu", password: "password123", tier: "free") }
    let(:vip_sender) { User.create!(email: "jk7425@nyu.edu", password: "password123", tier: "vip") }

    def past_transfer(sender, amount, at: Time.current, status: "completed")
      Transfer.create!(sender: sender, recipient: recipient, amount: amount, status: status, created_at: at)
    end

    describe ".sent_today_by" do
      it "adds up the sender's completed transfers from today only" do
        past_transfer(free_sender, 30)
        past_transfer(free_sender, 10)
        past_transfer(free_sender, 40, at: 1.day.ago)
        past_transfer(free_sender, 25, status: "cancelled")

        expect(Transfer.sent_today_by(free_sender)).to eq(40)
      end

      it "counts transfers still waiting for SMS verification so they cannot stack past the limit" do
        past_transfer(vip_sender, 400, status: "pending_verification")

        expect(Transfer.sent_today_by(vip_sender)).to eq(400)
        expect(build_transfer(sender: vip_sender, amount: 400)).to be_exceeds_daily_limit
      end
    end

    describe "#exceeds_daily_limit?" do
      it "uses 50 credits for Free senders and 500 for VIPs" do
        expect(build_transfer(sender: free_sender).daily_limit).to eq(50)
        expect(build_transfer(sender: vip_sender).daily_limit).to eq(500)
      end

      it "is true when today's total would pass the limit" do
        past_transfer(free_sender, 40)

        expect(build_transfer(sender: free_sender, amount: 20)).to be_exceeds_daily_limit
      end

      it "is false when today's total lands exactly on the limit" do
        past_transfer(vip_sender, 450)

        expect(build_transfer(sender: vip_sender, amount: 50)).not_to be_exceeds_daily_limit
      end

      it "starts again from zero the next day" do
        past_transfer(vip_sender, 500, at: 1.day.ago)

        expect(build_transfer(sender: vip_sender, amount: 500)).not_to be_exceeds_daily_limit
      end
    end
  end

  describe "audit trail" do
    let!(:sender_wallet) { Wallet.create!(user: sender, balance: 2_000) }

    it "logs every completed send" do
      transfer = build_transfer(amount: 750).tap(&:save!)
      transfer.complete!

      entry = AuditLog.find_by!(event: "transfer.sent")
      expect(entry).to have_attributes(user: sender, record_type: "Transfer", record_id: transfer.id)
      expect(entry.audited_changes).to include("amount" => 750, "recipient_id" => recipient.id,
                                               "channel" => "standard")
    end

    it "logs nothing when the sender cannot cover the send" do
      build_transfer(amount: 5_000).tap(&:save!).complete!
      expect(AuditLog.where(event: "transfer.sent")).to be_empty
    end
  end
end
