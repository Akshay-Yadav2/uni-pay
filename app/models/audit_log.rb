# Minimal audit trail. Named to match the step definitions on the admin audit
# log viewer branch (event / user / audited_changes) so the two can converge
# rather than compete.
class AuditLog < ApplicationRecord
  belongs_to :user, optional: true

  validates :event, presence: true

  scope :most_recent_first, -> { order(created_at: :desc) }
end
