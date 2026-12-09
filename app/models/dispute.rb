# A student's request to have one of their transfers looked at by an admin.
class Dispute < ApplicationRecord
  STATUSES = %w[open resolved rejected].freeze

  belongs_to :transfer
  belongs_to :opened_by, class_name: "User"
  belongs_to :resolved_by, class_name: "User", optional: true

  validates :reason, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :resolution_note, presence: true, unless: :open?
  validate :opened_by_a_party, :transfer_completed, :only_open_dispute, on: :create

  scope :awaiting_review, -> { where(status: "open").order(:created_at) }
  # Disputes staff have already reversed or rejected, the latest decision first.
  scope :decided, -> { where.not(status: "open").order(resolved_at: :desc, id: :desc) }

  # What staff did with it, in the words the dispute history shows.
  OUTCOMES = { "resolved" => "Reversed", "rejected" => "Rejected" }.freeze

  def outcome
    OUTCOMES.fetch(status, status.humanize)
  end

  def open?
    status == "open"
  end

  # Closes the dispute without moving any credits.
  def reject!(admin:, note:)
    return false unless open?

    return true if update(status: "rejected", resolution_note: note.to_s.strip.presence,
                          resolved_by: admin, resolved_at: Time.current)

    restore_attributes(%i[status resolution_note resolved_by_id resolved_at])
    false
  end

  private

  def opened_by_a_party
    return if transfer.nil? || [ transfer.sender_id, transfer.recipient_id ].include?(opened_by_id)

    errors.add(:base, "You can only dispute your own transfers")
  end

  def transfer_completed
    errors.add(:base, "Only completed transfers can be disputed") if transfer && transfer.status != "completed"
  end

  def only_open_dispute
    return unless transfer && Dispute.where(transfer: transfer, status: "open").exists?

    errors.add(:base, "This transfer already has an open dispute")
  end
end
