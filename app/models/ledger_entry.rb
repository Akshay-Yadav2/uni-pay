class LedgerEntry < ApplicationRecord
  ENTRY_TYPES = %w[event_credit transfer_in transfer_out platform_fee redemption reversal vip_upgrade].freeze
  # History page filter value => entry type it keeps.
  HISTORY_FILTERS = { "sent" => "transfer_out", "received" => "transfer_in", "event_credit" => "event_credit" }.freeze

  belongs_to :wallet

  validates :amount, numericality: { only_integer: true, other_than: 0 }
  validates :description, presence: true
  validates :entry_type, inclusion: { in: ENTRY_TYPES }

  scope :newest_first, -> { order(created_at: :desc) }
  scope :created_today, -> { where(created_at: Time.current.all_day) }
  scope :transfers_out, -> { where(entry_type: "transfer_out") }
  scope :of_type, ->(filter) { HISTORY_FILTERS.key?(filter) ? where(entry_type: HISTORY_FILTERS[filter]) : all }

  def display_date
    created_at.strftime("%b %-d, %Y")
  end

  def signed_amount
    amount.positive? ? "+#{amount}" : amount.to_s
  end
end
