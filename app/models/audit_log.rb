# Append-only audit trail (spec section 2.8): logins, tier changes, every send, admin
# reversals, Twilio SMS and SendGrid emails. Read by admins in the audit log viewer.
class AuditLog < ApplicationRecord
  belongs_to :user, optional: true

  validates :event, presence: true
  validates :ip_address, presence: true

  scope :most_recent_first, -> { order(created_at: :desc) }
  scope :newest_first, -> { order(created_at: :desc, id: :desc) }
  scope :for_event, ->(event) { where(event: event) }
  scope :for_email, ->(email) { joins(:user).where(users: { email: email.to_s.strip.downcase }) }
  scope :between, ->(from, to) { where(created_at: from.beginning_of_day..to.end_of_day) }

  # Writes an entry, taking the IP from the current request. Entries written outside a
  # web request (background jobs, services) are marked as coming from the system.
  def self.record!(event, user: nil, record: nil, changes: {})
    create!(event: event, user: user, record_type: record&.class&.name, record_id: record&.id,
            audited_changes: changes, ip_address: Current.ip_address || "system")
  end

  # Saved entries can never be edited or deleted.
  def readonly?
    persisted? || super
  end
end
