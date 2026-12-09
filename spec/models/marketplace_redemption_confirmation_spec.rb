require "rails_helper"

RSpec::Matchers.define_negated_matcher :not_have_enqueued_job, :have_enqueued_job

RSpec.describe MarketplaceRedemption, "confirmation email" do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:student) { User.create!(name: "Ana Lopez", email: "al1234@nyu.edu", password: "password123", tenant: tenant) }
  let(:item) { MarketplaceItem.create!(tenant: tenant, name: "NYU Hoodie", credit_cost: 60, required_tier: "free") }

  before { student.create_wallet!(balance: 100) }

  it "queues the confirmation email once the reward is redeemed" do
    redemption = nil

    expect { redemption = described_class.redeem!(user: student, marketplace_item: item) }
      .to have_enqueued_job(DeliverRedemptionConfirmationJob).with { |id| expect(id).to eq(described_class.last.id) }
    expect(redemption).to be_persisted
  end

  it "sends no email when the redemption fails" do
    student.wallet.update!(balance: 10)

    expect { described_class.redeem!(user: student, marketplace_item: item) }
      .to raise_error(described_class::InsufficientCredits)
      .and not_have_enqueued_job(DeliverRedemptionConfirmationJob)
  end

  it "sends no second email for a reward already redeemed" do
    described_class.redeem!(user: student, marketplace_item: item)

    expect { described_class.redeem!(user: student, marketplace_item: item) }
      .to raise_error(described_class::AlreadyRedeemed)
      .and not_have_enqueued_job(DeliverRedemptionConfirmationJob)
  end

  describe "pass tokens" do
    let(:redemption) { described_class.create!(user: student, marketplace_item: item, credits_spent: 60) }

    it "finds the redemption from its pass token" do
      expect(described_class.find_by_pass_token(redemption.pass_token)).to eq(redemption)
    end

    it "finds nothing for a blank, made-up or altered token" do
      expect(described_class.find_by_pass_token(nil)).to be_nil
      expect(described_class.find_by_pass_token("made-up")).to be_nil
      expect(described_class.find_by_pass_token("#{redemption.pass_token}x")).to be_nil
    end
  end
end
