class Event < ApplicationRecord
  has_secure_token :checkin_token

  belongs_to :tenant, optional: true
  has_many :event_checkins, dependent: :destroy

  # Organizers do not pick a closing time: check-in stays open for a few hours after the start.
  CHECKIN_WINDOW = 3.hours

  # Check-in opens a little before the start so students at the door can scan.
  CHECKIN_OPENS_EARLY = 15.minutes

  # The most credits one check-in can pay, so an organizer cannot print money.
  MAX_CREDIT_AMOUNT = 500

  validates :title, presence: true
  validates :credit_amount, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: MAX_CREDIT_AMOUNT }
  validates :checkin_closes_at, presence: true

  # Rules for events made through the organizer form (validation context :organizer).
  # Events created elsewhere, e.g. in tests, are not held to them.
  before_validation :default_checkin_window, on: :organizer
  validates :event_date, presence: true, on: :organizer
  validate :event_date_in_the_future, on: :organizer
  after_validation :forget_derived_checkin_error, on: :organizer

  def checkin_open?
    checkin_started? && checkin_closes_at.present? && Time.current < checkin_closes_at
  end

  def checkin_started?
    event_date.nil? || Time.current >= checkin_opens_at
  end

  def checkin_opens_at
    event_date - CHECKIN_OPENS_EARLY if event_date
  end

  def open_to?(user)
    tenant_id.nil? || tenant_id == user.tenant_id
  end

  def checked_in?(user)
    event_checkins.exists?(user: user)
  end

  # Whether the user can claim this event right now:
  # :available, :other_tenant, :already_checked_in, :not_started or :closed.
  def checkin_status_for(user)
    return :other_tenant unless open_to?(user)
    return :already_checked_in if checked_in?(user)
    return :not_started unless checkin_started?
    return :closed unless checkin_open?

    :available
  end

  # Records the check-in and pays the credits.
  # Returns :checked_in, or the reason it could not (see checkin_status_for).
  def check_in!(user)
    status = checkin_status_for(user)
    return status unless status == :available

    wallet = user.wallet!
    transaction do
      event_checkins.create!(user: user)
      wallet.credit!(credit_amount, description: "Event: #{title} check-in")
    end
    :checked_in
  end

  private

  def event_date_in_the_future
    return if event_date.blank?

    errors.add(:event_date, "must be in the future") unless event_date.future?
  end

  # The closing time is worked out from the date, so a missing date is the only thing worth reporting.
  def forget_derived_checkin_error
    errors.delete(:checkin_closes_at) if event_date.blank?
  end

  def default_checkin_window
    self.checkin_closes_at ||= event_date + CHECKIN_WINDOW if event_date.present?
  end
end
