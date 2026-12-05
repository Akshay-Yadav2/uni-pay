class Wallet < ApplicationRecord
  DAILY_TRANSFER_LIMITS = { "free" => 50, "vip" => 500 }.freeze
  RECENT_ENTRIES_LIMIT = 10

  belongs_to :user
  has_many :ledger_entries, dependent: :destroy

  scope :for_tenant, ->(tenant) { tenant ? joins(:user).where(users: { tenant_id: tenant.id }) : none }
  # What a campus admin sees: their tenant's wallets, sorted by student name.
  scope :campus_directory, ->(tenant) { for_tenant(tenant).where(users: { deleted_at: nil }).includes(:user).order("users.name") }

  validates :user_id, uniqueness: true
  validates :balance, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  def formatted_balance
    "#{ActiveSupport::NumberHelper.number_to_delimited(balance)} credits"
  end

  def empty?
    balance.zero?
  end

  def daily_transfer_limit
    SystemParameter.daily_limit_for(user.tier)
  end

  def sent_today
    -ledger_entries.transfers_out.created_today.sum(:amount)
  end

  def remaining_daily_allowance
    [ daily_transfer_limit - sent_today, 0 ].max
  end

  def daily_limit_reached?
    remaining_daily_allowance.zero?
  end

  def recent_entries(limit = RECENT_ENTRIES_LIMIT)
    ledger_entries.newest_first.limit(limit)
  end

  def more_entries_than_recent?
    ledger_entries.count > RECENT_ENTRIES_LIMIT
  end

  def credit!(amount, description:)
    raise ArgumentError, "amount must be positive" unless amount.to_i.positive?

    transaction do
      lock!
      entry = ledger_entries.create!(amount: amount, description: description, entry_type: "event_credit")
      update!(balance: balance + amount)
      entry
    end
  end
end
