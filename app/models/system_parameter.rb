class SystemParameter < ApplicationRecord
  KEYS = %w[free_daily_transfer_limit vip_daily_transfer_limit].freeze
  DEFAULTS = {
    "free_daily_transfer_limit" => 50,
    "vip_daily_transfer_limit" => 500
  }.freeze

  validates :key, presence: true, inclusion: { in: KEYS }, uniqueness: true
  validates :value, numericality: { only_integer: true, greater_than: 0 }

  def self.daily_limit_for(tier)
    key = "#{tier}_daily_transfer_limit"
    find_by(key: key)&.value || DEFAULTS.fetch(key)
  end
end
