require "rails_helper"

RSpec.describe PaydropRequest, type: :model do
  let(:akshay) { User.create!(name: "Akshay Yadav", email: "ay3417@nyu.edu", password: "password123", tier: "vip") }
  let(:maya) { User.create!(name: "Maya Rao", email: "mr1234@nyu.edu", password: "password123") }

  before do
    akshay.create_wallet!(balance: 200)
    maya.create_wallet!(balance: 50)
  end

  def request_for(amount)
    PaydropRequest.new(sender: akshay, recipient: maya, amount: amount)
  end

  describe "validations" do
    it "is valid for a VIP sender with enough credits" do
      expect(request_for(25)).to be_valid
    end

    it "gives a new request a 6 digit code that expires in 2 minutes" do
      freeze_time do
        paydrop = PaydropRequest.create!(sender: akshay, recipient: maya, amount: 25)
        expect(paydrop.code).to match(/\A\d{6}\z/)
        expect(paydrop.expires_at).to eq(2.minutes.from_now)
        expect(paydrop.status).to eq("pending")
      end
    end

    [ "0", "-5" ].each do |amount|
      it "rejects an amount of #{amount}" do
        paydrop = request_for(amount)
        expect(paydrop).not_to be_valid
        expect(paydrop.errors.full_messages).to include("Amount must be greater than 0")
      end
    end

    it "rejects a fractional amount" do
      paydrop = request_for("2.5")
      expect(paydrop).not_to be_valid
      expect(paydrop.errors.full_messages).to include("Amount must be a whole number")
    end

    it "rejects an amount above the sender's balance" do
      paydrop = request_for(250)
      expect(paydrop).not_to be_valid
      expect(paydrop.errors.full_messages).to include("Insufficient balance")
    end

    it "only lets VIP members send" do
      paydrop = PaydropRequest.new(sender: maya, recipient: akshay, amount: 5)
      expect(paydrop).not_to be_valid
      expect(paydrop.errors.full_messages).to include("PayDrop is available to NYU Violet VIP members only")
    end

    it "does not allow sending to yourself" do
      paydrop = PaydropRequest.new(sender: akshay, recipient: akshay, amount: 5)
      expect(paydrop).not_to be_valid
      expect(paydrop.errors[:recipient]).to include("cannot be the sender")
    end

    it "counts completed transfers sent today toward the 500 credit VIP limit" do
      akshay.wallet.update!(balance: 1000)
      Transfer.create!(sender: akshay, recipient: maya, amount: 480, status: "completed")
      paydrop = request_for(30)
      expect(paydrop).not_to be_valid
      expect(paydrop.errors.full_messages).to include("Daily transfer limit of 500 credits reached")
    end

    it "uses the configured VIP daily limit" do
      SystemParameter.create!(key: "vip_daily_transfer_limit", value: 100)
      akshay.wallet.update!(balance: 1000)
      Transfer.create!(sender: akshay, recipient: maya, amount: 80, status: "completed")

      paydrop = request_for(30)

      expect(paydrop).not_to be_valid
      expect(paydrop.errors.full_messages).to include("Daily transfer limit of 100 credits reached")
    end

    it "ignores transfers sent before today for the daily limit" do
      akshay.wallet.update!(balance: 1000)
      Transfer.create!(sender: akshay, recipient: maya, amount: 480, status: "completed", created_at: 1.day.ago)
      expect(request_for(30)).to be_valid
    end
  end

  describe "#confirm!" do
    let!(:paydrop) { PaydropRequest.create!(sender: akshay, recipient: maya, amount: 25) }

    it "moves the credits with a fee-free paydrop transfer when the code matches" do
      expect(paydrop.confirm!(paydrop.code)).to eq(:completed)
      expect(akshay.wallet.reload.balance).to eq(175)
      expect(maya.wallet.reload.balance).to eq(75)
      expect(paydrop.reload.status).to eq("completed")
      expect(paydrop.transfer).to have_attributes(channel: "paydrop", fee: 0, amount: 25, status: "completed")
    end

    it "does not move credits for a wrong code and counts the attempt" do
      expect(paydrop.confirm!("000000")).to eq(:incorrect)
      expect(paydrop.reload.attempts).to eq(1)
      expect(paydrop.status).to eq("pending")
      expect(akshay.wallet.reload.balance).to eq(200)
    end

    it "cancels the request on the third wrong code" do
      2.times { paydrop.confirm!("000000") }
      expect(paydrop.confirm!("000000")).to eq(:cancelled)
      expect(paydrop.reload.status).to eq("cancelled")
    end

    it "refuses the right code once the request is cancelled" do
      3.times { paydrop.confirm!("000000") }
      expect(paydrop.confirm!(paydrop.code)).to eq(:cancelled)
      expect(maya.wallet.reload.balance).to eq(50)
    end

    it "expires after 2 minutes even with the right code" do
      travel 3.minutes do
        expect(paydrop.confirm!(paydrop.code)).to eq(:expired)
      end
      expect(paydrop.reload.status).to eq("expired")
      expect(maya.wallet.reload.balance).to eq(50)
    end

    it "cannot be confirmed twice" do
      paydrop.confirm!(paydrop.code)
      expect(paydrop.confirm!(paydrop.code)).to eq(:completed)
      expect(akshay.wallet.reload.balance).to eq(175)
    end

    it "reports insufficient balance if the sender spent the credits meanwhile" do
      akshay.wallet.update!(balance: 10)
      expect(paydrop.confirm!(paydrop.code)).to eq(:insufficient_balance)
      expect(paydrop.reload.status).to eq("pending")
      expect(maya.wallet.reload.balance).to eq(50)
    end
  end

  describe ".incoming_for" do
    it "returns the newest pending request sent to the user" do
      paydrop = PaydropRequest.create!(sender: akshay, recipient: maya, amount: 5)
      expect(PaydropRequest.incoming_for(maya)).to eq(paydrop)
      expect(PaydropRequest.incoming_for(akshay)).to be_nil
    end
  end
end
