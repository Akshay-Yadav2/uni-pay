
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

  describe "#dispute_staff?" do
    it "is true for admins and moderators only" do
      staff = %w[admin moderator].map { |role| User.new(role: role) }
      others = %w[student organizer merchant].map { |role| User.new(role: role) }

      expect(staff).to all(be_dispute_staff)
      expect(others).to all(satisfy { |user| !user.dispute_staff? })
    end
  end

  describe "#display_name" do
    it "uses the name and falls back to the email" do
      expect(build_user.display_name).to eq("Hena")
      expect(build_user(name: "").display_name).to eq("hena@nyu.edu")
    end
  end

  describe "#role_name and #role_description" do
    it "names every role in plain words" do
      names = User::ROLES.to_h { |role| [ role, User.new(role: role).role_name ] }

      expect(names).to eq("student" => "Student", "organizer" => "Organizer", "merchant" => "Merchant",
                          "moderator" => "Moderator", "admin" => "Admin")
    end

    it "says what each role can do" do
      User::ROLES.each do |role|
        expect(User.new(role: role).role_description).to be_present
      end
    end

    it "describes a role in terms of its own pages" do
      expect(User.new(role: "moderator").role_description).to include("disputes")
      expect(User.new(role: "organizer").role_description).to include("events")
      expect(User.new(role: "merchant").role_description).to include("checkout")
    end
  end

  describe "#wallet!" do
    it "returns the existing wallet" do
      user = build_user.tap(&:save!)
      wallet = Wallet.create!(user: user, balance: 40)
      expect(user.wallet!).to eq(wallet)
    end

    it "creates an empty wallet when there is none yet" do
      user = build_user.tap(&:save!)
      expect { user.wallet! }.to change(Wallet, :count).by(1)
      expect(user.wallet.balance).to eq(0)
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

  # VIP is a student plan: staff accounts run the app and never buy it.
  describe "#vip_eligible?" do
    it "is true for students and event organizers" do
      expect(build_user(role: "student")).to be_vip_eligible
      expect(build_user(role: "organizer")).to be_vip_eligible
    end

    it "is false for merchants, moderators and admins" do
      %w[merchant moderator admin].each do |role|
        expect(build_user(role: role)).not_to be_vip_eligible
      end
    end
  end

  describe "VIP upgrades for staff accounts" do
    let(:merchant) { User.create!(name: "Campus Cafe", email: "cafe@nyu.edu", password: "password123", role: "merchant") }
    let!(:wallet) { Wallet.create!(user: merchant, balance: 300) }

    it "refuses to sell VIP for credits and takes nothing" do
      expect(merchant.upgrade_to_vip(ip_address: "127.0.0.1")).to be(false)
      expect(merchant.reload).not_to be_vip
      expect(wallet.reload.balance).to eq(300)
    end

    it "refuses to switch a staff account to VIP from a card payment" do
      expect(merchant.upgrade_to_vip_by_card(stripe_session_id: "cs_test_paid", ip_address: "127.0.0.1")).to be(false)
      expect(merchant.reload).not_to be_vip
    end
  end

  describe "#upgrade_to_vip" do
    let(:student) { User.create!(name: "Fiona Free", email: "ff1000@nyu.edu", password: "password123") }

    def upgrade
      student.upgrade_to_vip(ip_address: "127.0.0.1")
    end

    context "with enough credits" do
      let!(:wallet) { Wallet.create!(user: student, balance: 300) }

      it "makes the student a VIP and takes 200 credits" do
        expect(upgrade).to be(true)
        expect(student.reload).to be_vip
        expect(wallet.reload.balance).to eq(100)
      end

      it "adds a VIP upgrade entry to the wallet" do
        upgrade

        expect(wallet.ledger_entries.newest_first.first).to have_attributes(description: "VIP upgrade", amount: -200, entry_type: "vip_upgrade")
      end

      it "writes the tier change to the audit log" do
        upgrade

        log = AuditLog.for_event("user.tier_change").last
        expect(log).to have_attributes(user: student, ip_address: "127.0.0.1")
        expect(log.audited_changes).to eq("tier" => %w[free vip])
      end

      it "works with exactly 200 credits, leaving 0" do
        wallet.update!(balance: 200)

        expect(upgrade).to be(true)
        expect(wallet.reload.balance).to eq(0)
      end
    end

    context "without enough credits" do
      let!(:wallet) { Wallet.create!(user: student, balance: 150) }

      it "changes nothing" do
        expect(upgrade).to be(false)
        expect(student.reload).not_to be_vip
        expect(wallet.reload.balance).to eq(150)
        expect(wallet.ledger_entries).to be_empty
        expect(AuditLog.count).to eq(0)
      end
    end

    it "does not charge a student who is already VIP" do
      student.update!(tier: "vip")
      wallet = Wallet.create!(user: student, balance: 600)

      expect(upgrade).to be(false)
      expect(wallet.reload.balance).to eq(600)
    end

    it "treats a student with no wallet as having no credits" do
      expect(upgrade).to be(false)
      expect(student.reload).not_to be_vip
    end
  end

  describe "#upgrade_to_vip_by_card" do
    let(:student) { User.create!(name: "Fiona Free", email: "ff1000@nyu.edu", password: "password123") }
    let!(:wallet) { Wallet.create!(user: student, balance: 300) }

    def upgrade
      student.upgrade_to_vip_by_card(stripe_session_id: "cs_test_paid", ip_address: "127.0.0.1")
    end

    it "makes the student a VIP without touching their credits" do
      expect(upgrade).to be(true)
      expect(student.reload).to be_vip
      expect(wallet.reload.balance).to eq(300)
      expect(wallet.ledger_entries).to be_empty
    end

    it "writes the tier change and the Stripe checkout to the audit log" do
      upgrade

      log = AuditLog.for_event("user.tier_change").last
      expect(log).to have_attributes(user: student, ip_address: "127.0.0.1")
      expect(log.audited_changes).to eq("tier" => %w[free vip], "paid_with" => "card", "stripe_session" => "cs_test_paid")
    end

    it "only upgrades once when Stripe confirms the same payment twice" do
      upgrade
      upgrade

      expect(upgrade).to be(true)
      expect(AuditLog.for_event("user.tier_change").count).to eq(1)
    end
  end

  describe "#plan_name" do
    it "names the VIP plan NYU Violet VIP and the other plan Free" do
      expect(build_user(tier: "vip").plan_name).to eq("NYU Violet VIP")
      expect(build_user(tier: "free").plan_name).to eq("Free")
    end
  end

  describe ".recipients_for" do
    let(:tenant) { Tenant.create!(name: "NYU Tandon") }
    let(:sender) { User.create!(name: "Jayant Katiyar", email: "jk7425@nyu.edu", password: "password123", tenant: tenant) }

    before do
      User.create!(name: "Abhigam Shah", email: "as23662@nyu.edu", password: "password123", tenant: tenant)
      other_tenant = Tenant.create!(name: "Other School")
      User.create!(
        name: "Abhi Other School",
        email: "abhi.other@nyu.edu",
        password: "password123",
        tenant: other_tenant
      )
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

    it "finds users by their NYU email too" do
      expect(User.recipients_for(sender, "AS23662@nyu.edu").map(&:name)).to eq([ "Abhigam Shah" ])
    end
  end

  describe ".recipient_typed_by" do
    let(:tenant) { Tenant.create!(name: "NYU Tandon") }
    let(:sender) { User.create!(name: "Jayant Katiyar", email: "jk7425@nyu.edu", password: "password123", tenant: tenant) }
    let!(:abhigam) { User.create!(name: "Abhigam Shah", email: "as23662@nyu.edu", password: "password123", tenant: tenant) }

    it "matches the full name ignoring case and extra spaces" do
      expect(User.recipient_typed_by(sender, "  abhigam   SHAH ")).to eq(abhigam)
    end

    it "matches the NYU email ignoring case" do
      expect(User.recipient_typed_by(sender, "AS23662@NYU.EDU")).to eq(abhigam)
    end

    it "does not match part of a name" do
      expect(User.recipient_typed_by(sender, "Abhigam")).to be_nil
    end

    it "returns nobody when two students share the typed name" do
      User.create!(name: "Abhigam Shah", email: "abhigam.two@nyu.edu", password: "password123", tenant: tenant)

      expect(User.recipient_typed_by(sender, "Abhigam Shah")).to be_nil
    end

    it "never matches the sender or a student on another campus" do
      User.create!(name: "Hena Patel", email: "hena@nyu.edu", password: "password123", tenant: Tenant.create!(name: "NYU Stern"))

      expect(User.recipient_typed_by(sender, "jk7425@nyu.edu")).to be_nil
      expect(User.recipient_typed_by(sender, "Hena Patel")).to be_nil
    end
  end
end
