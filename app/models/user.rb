class User < ApplicationRecord
  TIERS = %w[free vip].freeze
  ROLES = %w[student organizer merchant admin].freeze

  has_secure_password

  normalizes :email, with: ->(email) { email.strip.downcase }

  belongs_to :tenant, optional: true
  has_one :wallet, dependent: :destroy

  validates :email, presence: true, uniqueness: { case_sensitive: false }
  validates :tier, inclusion: { in: TIERS }
  validates :role, inclusion: { in: ROLES }

  def vip?
    tier == "vip"
  end

  def tier_label
    vip? ? "VIP" : tier.capitalize
  end
end
