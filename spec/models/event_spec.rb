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
end
