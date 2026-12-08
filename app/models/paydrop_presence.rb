# Where a user's phone last told PayDrop it was. The nearby list is built from these.
class PaydropPresence < ApplicationRecord
  # Indoors, phone GPS is often 20-50 m off, so a tighter radius misses friends standing side by side.
  RADIUS_METERS = 50
  FRESH_FOR = 5.minutes
  EARTH_RADIUS_METERS = 6_371_000.0

  belongs_to :user

  validates :user_id, uniqueness: true
  validates :latitude, numericality: { greater_than_or_equal_to: -90, less_than_or_equal_to: 90 }
  validates :longitude, numericality: { greater_than_or_equal_to: -180, less_than_or_equal_to: 180 }
  validates :last_seen_at, presence: true

  scope :fresh, -> { where(last_seen_at: FRESH_FOR.ago..) }

  # Other users seen recently within the radius, closest first.
  def self.nearby_for(user, radius: RADIUS_METERS)
    origin = fresh.find_by(user: user)
    return [] unless origin

    fresh.where.not(user_id: user.id).includes(:user)
         .map { |presence| [ presence, origin.distance_to(presence) ] }
         .select { |_presence, meters| meters <= radius }
         .sort_by { |_presence, meters| meters }
         .map { |presence, _meters| presence.user }
  end

  def self.nearby?(user, other)
    nearby_for(user).include?(other)
  end

  # Haversine distance in meters.
  def distance_to(other)
    lat1, lat2 = to_radians(latitude), to_radians(other.latitude)
    dlat = lat2 - lat1
    dlng = to_radians(other.longitude) - to_radians(longitude)
    a = Math.sin(dlat / 2)**2 + Math.cos(lat1) * Math.cos(lat2) * Math.sin(dlng / 2)**2
    2 * EARTH_RADIUS_METERS * Math.asin(Math.sqrt(a))
  end

  private

  def to_radians(degrees)
    degrees.to_f * Math::PI / 180
  end
end
