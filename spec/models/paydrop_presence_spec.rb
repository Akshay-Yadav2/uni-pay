require "rails_helper"

RSpec.describe PaydropPresence, type: :model do
  let(:origin) { { latitude: 40.729513, longitude: -73.996461 } }
  let(:meters_per_degree) { 111_320.0 }

  let(:akshay) { User.create!(name: "Akshay Yadav", email: "ay3417@nyu.edu", password: "password123", tier: "vip") }
  let(:maya) { User.create!(name: "Maya Rao", email: "mr1234@nyu.edu", password: "password123") }
  let(:fred) { User.create!(name: "Free Fred", email: "ff9999@nyu.edu", password: "password123") }

  def place(user, meters_north: 0, seen: Time.current)
    PaydropPresence.create!(user: user, latitude: origin[:latitude] + (meters_north / meters_per_degree),
                            longitude: origin[:longitude], last_seen_at: seen)
  end

  describe "validations" do
    it "is valid with a user, coordinates and a last seen time" do
      expect(PaydropPresence.new(user: akshay, **origin, last_seen_at: Time.current)).to be_valid
    end

    it "rejects a latitude outside -90..90" do
      presence = PaydropPresence.new(user: akshay, latitude: 91, longitude: 0, last_seen_at: Time.current)
      expect(presence).not_to be_valid
      expect(presence.errors[:latitude]).to be_present
    end

    it "rejects a longitude outside -180..180" do
      presence = PaydropPresence.new(user: akshay, latitude: 0, longitude: -181, last_seen_at: Time.current)
      expect(presence).not_to be_valid
      expect(presence.errors[:longitude]).to be_present
    end

    it "keeps one presence per user" do
      place(akshay)
      duplicate = PaydropPresence.new(user: akshay, **origin, last_seen_at: Time.current)
      expect(duplicate).not_to be_valid
    end
  end

  describe "#distance_to" do
    it "measures the gap in meters" do
      expect(place(akshay).distance_to(place(maya, meters_north: 10))).to be_within(0.5).of(10)
    end
  end

  describe ".nearby_for" do
    before { place(akshay) }

    it "lists users within 50 meters" do
      place(maya, meters_north: 10)
      expect(PaydropPresence.nearby_for(akshay)).to eq([ maya ])
    end

    # Indoors, phone GPS is often 20-50 m off, so two friends side by side can read 40 m apart.
    it "still lists a friend whose phone reads 40 meters away" do
      place(maya, meters_north: 40)
      expect(PaydropPresence.nearby_for(akshay)).to eq([ maya ])
    end

    it "leaves out users further than 50 meters" do
      place(maya, meters_north: 80)
      expect(PaydropPresence.nearby_for(akshay)).to be_empty
    end

    it "never lists the user themself" do
      expect(PaydropPresence.nearby_for(akshay)).not_to include(akshay)
    end

    it "leaves out users whose location is stale" do
      place(maya, meters_north: 5, seen: 10.minutes.ago)
      expect(PaydropPresence.nearby_for(akshay)).to be_empty
    end

    it "sorts the closest user first" do
      place(fred, meters_north: 12)
      place(maya, meters_north: 3)
      expect(PaydropPresence.nearby_for(akshay)).to eq([ maya, fred ])
    end

    it "is empty when the user has not shared a location" do
      place(maya, meters_north: 5)
      expect(PaydropPresence.nearby_for(fred)).to be_empty
    end
  end
end
