require "rails_helper"

RSpec.describe Event, type: :model do
  def build_event(attrs = {})
    Event.new({ title: "HackNYU", event_date: 1.hour.ago, credit_amount: 25,
                checkin_closes_at: 3.hours.from_now }.merge(attrs))
  end

  describe "validations" do
    it "is valid with a title, date, credit amount and closing time" do
      expect(build_event).to be_valid
    end

    it "requires a title" do
      event = build_event(title: "")
      expect(event).not_to be_valid
      expect(event.errors[:title]).to include("can't be blank")
    end

    it "requires a positive whole number of credits" do
      expect(build_event(credit_amount: 0)).not_to be_valid
      expect(build_event(credit_amount: -5)).not_to be_valid
      expect(build_event(credit_amount: 2.5)).not_to be_valid
    end

    it "caps the credits paid per check-in" do
      expect(build_event(credit_amount: Event::MAX_CREDIT_AMOUNT)).to be_valid

      event = build_event(credit_amount: Event::MAX_CREDIT_AMOUNT + 1)
      expect(event).not_to be_valid
      expect(event.errors[:credit_amount])
        .to include("must be less than or equal to #{Event::MAX_CREDIT_AMOUNT}")
    end

    it "requires a check-in closing time" do
      expect(build_event(checkin_closes_at: nil)).not_to be_valid
    end
  end

  describe "check-in token" do
    it "is generated automatically when the event is created" do
      event = build_event.tap(&:save!)
      expect(event.checkin_token).to be_present
    end

    it "is different for every event" do
      first = build_event.tap(&:save!)
      second = build_event(title: "Career Fair").tap(&:save!)
      expect(first.checkin_token).not_to eq(second.checkin_token)
    end
  end

  describe "#checkin_open?" do
    it "is open before the closing time" do
      expect(build_event(checkin_closes_at: 1.minute.from_now)).to be_checkin_open
    end

    it "is closed after the closing time" do
      expect(build_event(checkin_closes_at: 1.minute.ago)).not_to be_checkin_open
    end
  end

  describe "tenant restrictions" do
    let(:tandon) { Tenant.create!(name: "NYU Tandon") }
    let(:stern) { Tenant.create!(name: "NYU Stern") }
    let(:tandon_student) { User.create!(email: "ana@nyu.edu", password: "password123", tenant: tandon) }
    let(:stern_student) { User.create!(email: "ben@nyu.edu", password: "password123", tenant: stern) }

    it "is open to students of the same tenant only" do
      event = build_event(tenant: tandon)
      expect(event.open_to?(tandon_student)).to be(true)
      expect(event.open_to?(stern_student)).to be(false)
    end

    it "is open to everyone when the event has no tenant" do
      expect(build_event(tenant: nil).open_to?(stern_student)).to be(true)
    end

    it "refuses to pay credits to a student from another tenant" do
      event = build_event(tenant: tandon).tap(&:save!)
      Wallet.create!(user: stern_student, balance: 50)

      expect(event.check_in!(stern_student)).to eq(:other_tenant)
      expect(stern_student.wallet.reload.balance).to eq(50)
      expect(event.event_checkins).to be_empty
    end

    it "pays credits to a student from the same tenant" do
      event = build_event(tenant: tandon).tap(&:save!)
      Wallet.create!(user: tandon_student, balance: 50)

      expect(event.check_in!(tandon_student)).to eq(:checked_in)
      expect(tandon_student.wallet.reload.balance).to eq(75)
    end
  end

  describe "#checkin_status_for" do
    let(:tandon) { Tenant.create!(name: "NYU Tandon") }
    let(:student) { User.create!(email: "status@nyu.edu", password: "password123", tenant: tandon) }

    it "is available when the student can still claim" do
      expect(build_event(tenant: tandon).checkin_status_for(student)).to eq(:available)
    end

    it "explains why the student cannot claim" do
      expect(build_event(tenant: Tenant.create!(name: "NYU Stern")).checkin_status_for(student)).to eq(:other_tenant)
      expect(build_event(checkin_closes_at: 1.minute.ago).checkin_status_for(student)).to eq(:closed)

      event = build_event.tap(&:save!)
      EventCheckin.create!(user: student, event: event)
      expect(event.checkin_status_for(student)).to eq(:already_checked_in)
    end
  end
end
