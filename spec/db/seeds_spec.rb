require "rails_helper"

RSpec.describe "db/seeds.rb" do
  def run_seeds
    load Rails.root.join("db/seeds.rb")
  end

  def user(email)
    User.find_by!(email: email)
  end

  before { run_seeds }

  it "creates the NYU campuses" do
    expect(Tenant.pluck(:name)).to include("NYU Tandon", "NYU CAS", "NYU Stern", "NYU Abu Dhabi")
  end

  it "creates a demo user for every role on the Tandon campus, all with the demo password" do
    tandon = Tenant.find_by!(name: "NYU Tandon")
    %w[student organizer merchant moderator admin].each do |role|
      demo = User.where(tenant: tandon, role: role).first
      expect(demo).to be_present, "missing a #{role}"
      expect(demo.authenticate("password123")).to be_truthy
    end
  end

  it "gives the students a Free and a VIP account with credits and some history" do
    expect(user("vip.student@nyu.edu")).to have_attributes(tier: "vip")
    expect(user("free.student@nyu.edu")).to have_attributes(tier: "free")
    expect(user("vip.student@nyu.edu").wallet.balance).to be > 200
    expect(user("vip.student@nyu.edu").wallet.ledger_entries.count).to be >= 3
  end

  it "links the merchant staff account to a merchant that has marketplace items, including a VIP-only one" do
    merchant_staff = user("merchant@nyu.edu")
    expect(merchant_staff).to be_merchant_staff
    items = MarketplaceItem.where(tenant: merchant_staff.tenant)
    expect(items.count).to be >= 2
    expect(items.where(required_tier: "vip")).to exist
  end

  it "has an upcoming event with an open check-in and an unused redemption token for the checkout demo" do
    expect(Event.where("checkin_closes_at > ?", Time.current)).to exist
    expect(RedemptionToken.where(status: "unused")).to exist
  end

  it "can run again without creating duplicates" do
    expect { run_seeds }.not_to change { [ User.count, Merchant.count, MarketplaceItem.count, Event.count, LedgerEntry.count ] }
  end
end
