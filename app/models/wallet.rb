class Wallet < ApplicationRecord
  DAILY_TRANSFER_LIMITS = { "free" => 50, "pro" => 500 }.freeze

  belongs_to :user

  validates :user_id, uniqueness: true
  validates :balance, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  def formatted_balance
    "#{ActiveSupport::NumberHelper.number_to_delimited(balance)} credits"
  end

  def empty?
    balance.zero?
  end

  def daily_transfer_limit
    DAILY_TRANSFER_LIMITS.fetch(user&.tier.to_s, DAILY_TRANSFER_LIMITS["free"])
  end

  # TODO: subtract credits sent today once LedgerEntry is available
  # from the transfer features.
  def remaining_daily_allowance
    daily_transfer_limit
  end
end
