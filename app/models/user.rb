class User < ApplicationRecord
  TIERS = %w[free vip].freeze
  VIP_UPGRADE_COST = 200
  ROLES = %w[student organizer merchant admin].freeze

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

  # Pays for VIP from the wallet. Returns true on success, or false (changing nothing) for a VIP
  # or a student without enough credits.
  def upgrade_to_vip(ip_address:)
    return false if vip? || wallet.nil? || wallet.balance < VIP_UPGRADE_COST

    transaction do
      wallet.lock!
      wallet.ledger_entries.create!(amount: -VIP_UPGRADE_COST, description: "VIP upgrade", entry_type: "vip_upgrade")
      wallet.update!(balance: wallet.balance - VIP_UPGRADE_COST)
      update!(tier: "vip")
      AuditLog.create!(user: self, event: "user.tier_change", record_type: "User", record_id: id,
                       audited_changes: { "tier" => %w[free vip] }, ip_address: ip_address)
    end

    true
  end

  def plan_name
    vip? ? "NYU Violet VIP" : "Free"
  end

  def tier_label
    vip? ? "VIP" : tier.capitalize
  end
end
