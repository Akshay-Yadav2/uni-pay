class Wallet < ApplicationRecord
  RECENT_ENTRIES_LIMIT = 10

  belongs_to :user
  has_many :ledger_entries, dependent: :destroy

  scope :for_tenant, ->(tenant) { tenant ? joins(:user).where(users: { tenant_id: tenant.id }) : none }
  # What an admin sees: one campus's wallets, or every campus's when tenant is nil, sorted by student name.
  scope :campus_directory, lambda { |tenant|
    wallets = joins(:user).where(users: { deleted_at: nil }).includes(user: :tenant).order("users.name")
    tenant ? wallets.where(users: { tenant_id: tenant.id }) : wallets
  }

  validates :user_id, uniqueness: true
  validates :balance, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  def formatted_balance
    return "∞ credits" if user&.unlimited_credits?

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

  # Adds credits bought by card. A Stripe payment is only ever credited once, so the return
  # page and the webhook can both call this safely. Returns the credits for that payment.
  def add_card_top_up!(credits, dollars:, stripe_session_id:)
    transaction do
      lock!
      unless LedgerEntry.exists?(stripe_session_id: stripe_session_id)
        ledger_entries.create!(amount: credits, description: "Added money by card ($#{dollars})",
                               entry_type: "card_top_up", stripe_session_id: stripe_session_id)
        update!(balance: balance + credits)
        AuditLog.record!("wallet.card_top_up", user: user, record: self,
                         changes: { "credits" => credits, "amount_cents" => dollars * 100, "stripe_session" => stripe_session_id })
      end
    end
    credits
  end
end
