class Event < ApplicationRecord
  has_secure_token :checkin_token

  has_many :event_checkins, dependent: :destroy

  validates :title, presence: true
  validates :credit_amount, numericality: { only_integer: true, greater_than: 0 }
  validates :checkin_closes_at, presence: true

  def checkin_open?
    checkin_closes_at.present? && Time.current < checkin_closes_at
  end
end
