class LedgerEntry < ApplicationRecord
  ENTRY_TYPES = %w[event_credit transfer_in transfer_out platform_fee redemption reversal vip_upgrade card_top_up welcome_bonus
                   shop_sale].freeze
  # History page filter value => entry types it keeps. Money added by card, the welcome bonus and
  # payments a shop took count as received.
  HISTORY_FILTERS = { "sent" => "transfer_out", "received" => %w[transfer_in card_top_up welcome_bonus shop_sale],
                      "event_credit" => "event_credit" }.freeze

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
