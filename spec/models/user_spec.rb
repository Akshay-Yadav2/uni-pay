require "rails_helper"

RSpec.describe User, type: :model do
  def build_user(attrs = {})
    User.new({ name: "Hena", email: "hena@nyu.edu", password: "password123" }.merge(attrs))
  end

  describe "validations" do
    it "is valid with a name, NYU email and password" do
      expect(build_user).to be_valid
    end

    it "requires an email" do
      user = build_user(email: nil)
      expect(user).not_to be_valid
      expect(user.errors[:email]).to include("can't be blank")
    end

    it "rejects an email that is already taken, ignoring case" do
      build_user.save!
      duplicate = build_user(email: "HENA@nyu.edu")
      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:email]).to include("has already been taken")
    end

    it "requires a password" do
      expect(build_user(password: nil)).not_to be_valid
    end

    it "only allows the free and vip tiers" do
      expect(build_user(tier: "free")).to be_valid
      expect(build_user(tier: "vip")).to be_valid
      expect(build_user(tier: "gold")).not_to be_valid
    end

    it "only allows known roles" do
      %w[student organizer merchant admin].each do |role|
        expect(build_user(role: role)).to be_valid
      end
      expect(build_user(role: "hacker")).not_to be_valid
    end
  end

  describe "defaults" do
    it "starts new users on the free tier as students" do
      user = build_user
      expect(user.tier).to eq("free")
      expect(user.role).to eq("student")
    end
  end

  describe "authentication" do
    it "authenticates with the right password only" do
      user = build_user.tap(&:save!)
      expect(user.authenticate("password123")).to eq(user)
      expect(user.authenticate("wrong")).to be(false)
    end
  end

  describe "#tier_label" do
    it "shows VIP in capitals and other tiers capitalized" do
      expect(build_user(tier: "vip").tier_label).to eq("VIP")
      expect(build_user(tier: "free").tier_label).to eq("Free")
    end
  end

  describe "#display_name" do
    it "uses the name and falls back to the email" do
      expect(build_user.display_name).to eq("Hena")
      expect(build_user(name: "").display_name).to eq("hena@nyu.edu")
    end
  end

  describe "associations" do
    it "has one wallet" do
      user = build_user.tap(&:save!)
      wallet = Wallet.create!(user: user, balance: 25)
      expect(user.reload.wallet).to eq(wallet)
    end
  end

  describe "#phone_verified?" do
    it "is true only once a number has been recorded and confirmed" do
      user = User.create!(email: "phone@nyu.edu", password: "password123")
      expect(user).not_to be_phone_verified

      user.update!(phone_number: "+15550001234")
      expect(user).not_to be_phone_verified

      user.update!(phone_verified_at: Time.current)
      expect(user).to be_phone_verified
    end
  end

  describe ".recipients_for" do
    let(:tenant) { Tenant.create!(name: "NYU Tandon") }
    let(:sender) { User.create!(name: "Jayant Katiyar", email: "jk7425@nyu.edu", password: "password123", tenant: tenant) }

    before do
      User.create!(name: "Abhigam Shah", email: "as23662@nyu.edu", password: "password123", tenant: tenant)
      User.create!(name: "Abhi Other School", email: "abhi@other.edu", password: "password123")
    end

    it "finds users in the sender's tenant whose name contains the search, ignoring case" do
      expect(User.recipients_for(sender, "abhi").map(&:name)).to eq([ "Abhigam Shah" ])
    end

    it "never offers the sender as a recipient" do
      expect(User.recipients_for(sender, "Jayant")).to be_empty
    end

    it "returns nobody for a blank search" do
      expect(User.recipients_for(sender, " ")).to be_empty
    end
  end
end
