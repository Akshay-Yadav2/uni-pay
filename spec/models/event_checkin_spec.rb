require "rails_helper"

RSpec.describe EventCheckin, type: :model do
  let(:event) { Event.create!(title: "HackNYU", event_date: 1.hour.ago, credit_amount: 25, checkin_closes_at: 1.hour.from_now) }
  let(:student) { User.create!(email: "student@nyu.edu", password: "password123") }

  it "belongs to a user and an event" do
    expect(EventCheckin.new(user: student, event: event)).to be_valid
    expect(EventCheckin.new(event: event)).not_to be_valid
    expect(EventCheckin.new(user: student)).not_to be_valid
  end

  it "only lets a student check in to an event once" do
    EventCheckin.create!(user: student, event: event)
    duplicate = EventCheckin.new(user: student, event: event)

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:user_id]).to include("has already checked in to this event")
  end

  it "lets different students check in to the same event" do
    other = User.create!(email: "friend@nyu.edu", password: "password123")
    EventCheckin.create!(user: student, event: event)

    expect(EventCheckin.new(user: other, event: event)).to be_valid
  end

  it "is reachable from the event" do
    checkin = EventCheckin.create!(user: student, event: event)
    expect(event.event_checkins).to contain_exactly(checkin)
  end
end
