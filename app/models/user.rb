class User < ApplicationRecord
  TIERS = %w[free vip].freeze
  ROLES = %w[student organizer merchant admin].freeze

  has_secure_password

  normalizes :email, with: ->(email) { email.strip.downcase }

  belongs_to :tenant, optional: true
  has_one :wallet, dependent: :destroy
  has_many :transactions, dependent: :destroy

  validates :email, presence: true, uniqueness: { case_sensitive: false }
  validates :tier, inclusion: { in: TIERS }
  validates :role, inclusion: { in: ROLES }

  def email_confirmed?
    email_confirmed_at.present?
  end

  def admin?
    role == "admin"
  end

  def display_name
    name.presence || email
  end

  def vip?
    tier == "vip"
  end

  def tier_label
    vip? ? "VIP" : tier.capitalize
  end
end
