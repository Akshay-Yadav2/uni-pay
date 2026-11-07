class Event < ApplicationRecord
  has_secure_token :checkin_token

  belongs_to :tenant, optional: true
  has_many :event_checkins, dependent: :destroy

  validates :title, presence: true
  validates :credit_amount, numericality: { only_integer: true, greater_than: 0 }
  validates :checkin_closes_at, presence: true

  # Organizers do not pick a closing time: check-in stays open for a few hours after the start.
  CHECKIN_WINDOW = 3.hours

  before_validation :default_checkin_window, on: :organizer

  def checkin_open?
    checkin_closes_at.present? && Time.current < checkin_closes_at
  end

  def open_to?(user)
    tenant_id.nil? || tenant_id == user.tenant_id
  end

  def checked_in?(user)
    event_checkins.exists?(user: user)
  end

  # Records the check-in and pays the credits.
  # Returns :checked_in, :other_tenant, :already_checked_in or :closed.
  def check_in!(user)
    return :other_tenant unless open_to?(user)
    return :already_checked_in if checked_in?(user)
    return :closed unless checkin_open?

    wallet = user.wallet || user.create_wallet!(balance: 0)
    transaction do
      event_checkins.create!(user: user)
      wallet.credit!(credit_amount, description: "Event: #{title} check-in")
    end
    :checked_in
  end

  private

  def default_checkin_window
    self.checkin_closes_at ||= event_date + CHECKIN_WINDOW if event_date.present?
  end
end
