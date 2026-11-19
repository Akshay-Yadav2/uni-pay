require "rails_helper"

RSpec.describe AuditLog, type: :model do
  let(:ana) { User.create!(name: "Ana Lopez", email: "ana@nyu.edu", password: "password123") }
  let(:ben) { User.create!(name: "Ben Carter", email: "ben@nyu.edu", password: "password123") }

  def log!(user: ana, event: "auth.login", at: Time.zone.parse("2026-10-21 10:00"), **attrs)
    AuditLog.create!(user: user, event: event, ip_address: "10.0.0.5", created_at: at, **attrs)
  end

  describe "validations" do
    it "is valid with a user, an event and a source IP" do
      expect(AuditLog.new(user: ana, event: "auth.login", ip_address: "10.0.0.5")).to be_valid
    end

    it "requires an event" do
      entry = AuditLog.new(user: ana, ip_address: "10.0.0.5")
      expect(entry).not_to be_valid
      expect(entry.errors[:event]).to include("can't be blank")
    end

    it "requires a source IP" do
      entry = AuditLog.new(user: ana, event: "auth.login")
      expect(entry).not_to be_valid
      expect(entry.errors[:ip_address]).to include("can't be blank")
    end

    it "allows entries that are not tied to a user (system events)" do
      expect(AuditLog.new(event: "system.boot", ip_address: "127.0.0.1")).to be_valid
    end
  end

  describe "associations" do
    it "belongs to the user who caused the event" do
      expect(log!.user).to eq(ana)
    end

    it "stores what changed as attribute => [old, new]" do
      entry = log!(event: "tier.upgrade", audited_changes: { "tier" => %w[free vip] })
      expect(entry.reload.audited_changes).to eq("tier" => %w[free vip])
    end
  end

  describe "append-only" do
    it "cannot be edited once saved" do
      entry = log!
      expect { entry.update!(event: "tampered") }.to raise_error(ActiveRecord::ReadOnlyRecord)
    end

    it "cannot be deleted once saved" do
      entry = log!
      expect { entry.destroy }.to raise_error(ActiveRecord::ReadOnlyRecord)
    end
  end

  describe "scopes" do
    let!(:old_login) { log!(event: "auth.login", at: Time.zone.parse("2026-10-20 09:00")) }
    let!(:upgrade) { log!(event: "tier.upgrade", at: Time.zone.parse("2026-10-21 10:15")) }
    let!(:ben_login) { log!(user: ben, event: "auth.login", at: Time.zone.parse("2026-10-24 08:05")) }

    it ".newest_first orders by time, newest at the top" do
      expect(AuditLog.newest_first).to eq([ ben_login, upgrade, old_login ])
    end

    it ".for_event keeps only one kind of event" do
      expect(AuditLog.for_event("tier.upgrade")).to eq([ upgrade ])
    end

    it ".for_email matches the user's email, ignoring case" do
      expect(AuditLog.for_email("BEN@nyu.edu")).to eq([ ben_login ])
    end

    it ".between includes both the start and the end day" do
      from = Date.new(2026, 10, 20)
      to = Date.new(2026, 10, 21)
      expect(AuditLog.between(from, to)).to contain_exactly(old_login, upgrade)
    end
  end

  describe ".record!" do
    after { Current.reset }

    it "uses the IP of the current request" do
      Current.ip_address = "10.1.2.3"
      entry = AuditLog.record!("auth.login", user: ana)
      expect(entry).to have_attributes(event: "auth.login", user: ana, ip_address: "10.1.2.3")
    end

    it "marks entries written outside a web request as coming from the system" do
      expect(AuditLog.record!("sms.sent").ip_address).to eq("system")
    end

    it "points the entry at the record it is about" do
      entry = AuditLog.record!("user.updated", user: ana, record: ben, changes: { "tier" => %w[free vip] })
      expect(entry).to have_attributes(record_type: "User", record_id: ben.id,
                                        audited_changes: { "tier" => %w[free vip] })
    end
  end
end
