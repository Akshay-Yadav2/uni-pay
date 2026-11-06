
class User < ApplicationRecord
  TIERS = %w[free vip].freeze
  ROLES = %w[student organizer merchant admin].freeze

  NYU_EMAIL_FORMAT = /\A[^@\s]+@nyu\.edu\z/i

  has_secure_password

  normalizes :email, with: ->(email) { email.strip.downcase }

  belongs_to :tenant, optional: true
  has_one :wallet, dependent: :destroy
  has_one :paydrop_presence, dependent: :destroy

  # PayDrop requests point at transfers, so they are removed before the transfers are.
  has_many :sent_paydrop_requests, class_name: "PaydropRequest", foreign_key: :sender_id, dependent: :destroy, inverse_of: :sender
  has_many :received_paydrop_requests, class_name: "PaydropRequest", foreign_key: :recipient_id, dependent: :destroy, inverse_of: :recipient
  has_many :sent_transfers, class_name: "Transfer", foreign_key: :sender_id, dependent: :destroy, inverse_of: :sender
  has_many :received_transfers, class_name: "Transfer", foreign_key: :recipient_id, dependent: :destroy, inverse_of: :recipient
  has_many :transactions, dependent: :destroy

  validates :email, presence: true, uniqueness: { case_sensitive: false }
  validates :email, format: {
    with: NYU_EMAIL_FORMAT,
    message: "must be a valid NYU email address"
  }, allow_blank: true

  validates :tier, inclusion: { in: TIERS }
  validates :role, inclusion: { in: ROLES }

  # Looks a student up by display name, never crossing a tenant boundary.
  def self.named_within_tenant(name, tenant)
    return nil if name.blank?

    where(tenant: tenant).find_by(name: name)
  end

  def email_confirmed?
    email_confirmed_at.present?
  end

  def admin?
    role == "admin"
  end

  def display_name
    name.presence || email
  end

  def phone_verified?
    phone_number.present? && phone_verified_at.present?
  end

  def vip?
    tier == "vip"
  end

  def tier_label
    vip? ? "VIP" : tier.capitalize
  end
end
