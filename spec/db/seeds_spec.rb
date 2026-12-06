require "rails_helper"

RSpec.describe "db/seeds.rb" do
  def run_seeds
    load Rails.root.join("db/seeds.rb")
  end

  def user(email)
    User.find_by!(email: email)
  end

  before { |example| run_seeds unless example.metadata[:production_seeds] }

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

  it "gives every other campus its own demo admin, so students who request that campus can be approved" do
    { "NYU CAS" => "admin.cas@nyu.edu", "NYU Stern" => "admin.stern@nyu.edu",
      "NYU Abu Dhabi" => "admin.abudhabi@nyu.edu" }.each do |campus, email|
      admin = user(email)
      expect(admin).to have_attributes(role: "admin", tenant: Tenant.find_by!(name: campus))
      expect(admin.authenticate("password123")).to be_truthy
    end
  end

  it "gives every campus at least one admin" do
    Tenant.find_each do |campus|
      expect(User.where(tenant: campus, role: "admin")).to exist, "#{campus.name} has no admin"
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

  describe "in production", :production_seeds do
    before { allow(Rails).to receive(:env).and_return(ActiveSupport::EnvironmentInquirer.new("production")) }

    after { ENV.delete("SEED_DEMO_DATA") }

    it "leaves out the demo accounts by default" do
      run_seeds
      expect(User.count).to eq(0)
    end

    it "loads the demo accounts when SEED_DEMO_DATA is true, for the class demo on Heroku" do
      ENV["SEED_DEMO_DATA"] = "true"
      run_seeds
      expect(user("admin@nyu.edu")).to be_present
      expect(user("admin.cas@nyu.edu")).to be_present
    end
  end
end
