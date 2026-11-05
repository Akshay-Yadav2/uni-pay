# Append-only audit trail. Rows are written by the app (SendGrid webhook
# rejections, denied admin access, transfer reversals) and read in the admin viewer.
class AuditLog < ApplicationRecord
  belongs_to :user, optional: true

  validates :event, presence: true
  validates :ip_address, presence: true

  scope :most_recent_first, -> { order(created_at: :desc) }
  scope :newest_first, -> { order(created_at: :desc, id: :desc) }
  scope :for_event, ->(event) { where(event: event) }
  scope :for_email, ->(email) { joins(:user).where(users: { email: email.to_s.strip.downcase }) }
  scope :between, ->(from, to) { where(created_at: from.beginning_of_day..to.end_of_day) }

  # Saved entries can never be edited or deleted.
  def readonly?
    persisted? || super
  end
end
