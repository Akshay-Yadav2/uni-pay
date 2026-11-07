require "rails_helper"

RSpec.describe Event, "when an organizer creates it", type: :model do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }

  def organizer_event(attrs = {})
    Event.new({ title: "Fall Festival", event_date: 7.days.from_now, tenant: tenant }.merge(attrs))
  end

  it "is valid with just a title and a future date" do
    expect(organizer_event.valid?(:organizer)).to be(true)
  end

  it "keeps check-in open until three hours after the event starts" do
    event = organizer_event
    event.valid?(:organizer)

    expect(event.checkin_closes_at).to be_within(1.second).of(event.event_date + 3.hours)
  end

  it "keeps a check-in closing time the organizer already chose" do
    chosen = 10.days.from_now
    event = organizer_event(checkin_closes_at: chosen)
    event.valid?(:organizer)

    expect(event.checkin_closes_at).to be_within(1.second).of(chosen)
  end

  it "pays the default 10 credits for checking in" do
    expect(organizer_event.credit_amount).to eq(10)
  end

  it "is saved with its own check-in token" do
    first = organizer_event
    second = organizer_event(title: "Career Fair")

    expect(first.save(context: :organizer)).to be(true)
    expect(second.save(context: :organizer)).to be(true)
    expect(first.checkin_token).to be_present
    expect(first.checkin_token).not_to eq(second.checkin_token)
  end

  describe "required details" do
    it "needs a title" do
      event = organizer_event(title: "")

      expect(event.valid?(:organizer)).to be(false)
      expect(event.errors[:title]).to include("can't be blank")
    end

    it "needs an event date" do
      event = organizer_event(event_date: nil)

      expect(event.valid?(:organizer)).to be(false)
      expect(event.errors[:event_date]).to include("can't be blank")
    end

    it "does not complain about the check-in time when the date is missing" do
      event = organizer_event(event_date: nil)
      event.valid?(:organizer)

      expect(event.errors[:checkin_closes_at]).to be_empty
    end

    it "must take place in the future" do
      event = organizer_event(event_date: 1.day.ago)

      expect(event.valid?(:organizer)).to be(false)
      expect(event.errors.full_messages).to include("Event date must be in the future")
    end

    it "cannot start at this very moment" do
      expect(organizer_event(event_date: Time.current).valid?(:organizer)).to be(false)
    end

    it "is valid when it starts a minute from now" do
      expect(organizer_event(event_date: 1.minute.from_now).valid?(:organizer)).to be(true)
    end

    it "still lets events that already happened be saved outside the organizer form" do
      past_event = Event.new(title: "HackNYU", event_date: 1.hour.ago, checkin_closes_at: 1.hour.from_now)

      expect(past_event).to be_valid
    end
  end
end
