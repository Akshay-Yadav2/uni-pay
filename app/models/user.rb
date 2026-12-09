
class User < ApplicationRecord
  TIERS = %w[free vip].freeze
  VIP_UPGRADE_COST = 200
  ROLES = %w[student organizer merchant moderator admin].freeze

  # What each role is for, in the words shown on the profile page.
  ROLE_DESCRIPTIONS = {
    "student" => "Earn, spend and send credits.",
    "organizer" => "Create campus events and QR codes, plus everything a student can do.",
    "merchant" => "Run the checkout terminal and see your income metrics.",
    "moderator" => "Review disputes: reverse or reject a transfer.",
    "admin" => "Approve campuses, change roles, set limits and read the audit log."
  }.freeze

  # Work accounts. They are labelled with their role, never with a student plan.
  STAFF_ROLES = %w[merchant moderator admin].freeze
  # Staff who hold no credits of their own. Admins hand credits out without limit instead.
  NO_CREDIT_ROLES = %w[moderator admin].freeze

  NYU_EMAIL_FORMAT = /\A[^@\s]+@nyu\.edu\z/i

  has_secure_password

  normalizes :email, with: ->(email) { email.strip.downcase }

  belongs_to :tenant, optional: true
  belongs_to :requested_tenant, class_name: "Tenant", optional: true
  belongs_to :merchant, optional: true
  has_one :wallet, dependent: :destroy
  has_one :paydrop_presence, dependent: :destroy

  # PayDrop requests point at transfers, so they are removed before the transfers are.
  has_many :sent_paydrop_requests, class_name: "PaydropRequest", foreign_key: :sender_id, dependent: :destroy, inverse_of: :sender
  has_many :received_paydrop_requests, class_name: "PaydropRequest", foreign_key: :recipient_id, dependent: :destroy, inverse_of: :recipient

  has_many :sent_transfers, class_name: "Transfer", foreign_key: :sender_id, dependent: :destroy, inverse_of: :sender
  has_many :received_transfers, class_name: "Transfer", foreign_key: :recipient_id, dependent: :destroy, inverse_of: :recipient

  has_many :transactions, dependent: :destroy
  has_many :redemption_tokens, dependent: :destroy
  has_many :marketplace_redemptions, dependent: :destroy

  validates :email, presence: true, uniqueness: { case_sensitive: false }
  validates :email, format: {
    with: NYU_EMAIL_FORMAT,
    message: "must be a valid NYU email address"
  }, allow_blank: true, unless: :deleted_at?

  validates :tier, inclusion: { in: TIERS }
  validates :role, inclusion: { in: ROLES }

  scope :active, -> { where(deleted_at: nil) }

  # Keep ledger and transfer records while removing this account's sign-in details.
  def close_account!
    transaction do
      update!(deleted_at: Time.current, name: "Deleted account",
              email: "deleted-#{SecureRandom.hex(16)}@nyu-pay.invalid",
              password: SecureRandom.base58(40), phone_number: nil, phone_verified_at: nil,
              email_confirmed_at: nil, role: "student", tier: "free", merchant: nil,
              requested_tenant: nil, api_token_version: api_token_version + 1)
      paydrop_presence&.destroy!
      PhoneVerification.where(user: self).delete_all
      AuditLog.record!("account.deleted", user: self, record: self)
    end
  end

  # Everyone the sender is allowed to send credits to: same tenant, never the sender.
  scope :sendable_by, ->(sender) { active.where(tenant_id: sender.tenant_id).where.not(id: sender.id) }

  # Sendable users whose name or email contains the search, ignoring case.
  def self.recipients_for(sender, query)
    return none if query.blank?

    pattern = "%#{sanitize_sql_like(query.strip.downcase)}%"
    sendable_by(sender).where("LOWER(name) LIKE :pattern OR LOWER(email) LIKE :pattern", pattern: pattern).order(:name)
  end

  # Sendable users whose full name or email is exactly what the sender typed, ignoring case and extra spaces.
  def self.recipients_named(sender, typed)
    typed = typed.to_s.squish.downcase
    return none if typed.blank?

    sendable_by(sender).where("LOWER(name) = :typed OR LOWER(email) = :typed", typed: typed)
  end

  # The one student the sender typed, or nil when nobody (or more than one student) matches.
  def self.recipient_typed_by(sender, typed)
    matches = recipients_named(sender, typed).limit(2).to_a
    matches.first if matches.one?
  end

  def email_confirmed?
    email_confirmed_at.present?
  end

  def admin?
    role == "admin"
  end

  def campus_approval_pending?
    tenant_id.nil? && requested_tenant_id.present?
  end

  # Moderators help admins by handling disputes, without the rest of the admin pages.
  def dispute_staff?
    role.in?(%w[moderator admin])
  end

  def event_organizer?
    role.in?(%w[organizer admin])
  end

  def merchant_staff?
    role == "merchant" && merchant.present?
  end

  def display_name
    name.presence || email
  end

  # The role as a person reads it: "Moderator", not "moderator".
  def role_name
    role.to_s.humanize
  end

  def role_description
    ROLE_DESCRIPTIONS.fetch(role, "")
  end

  # The student's wallet, created empty the first time it is needed.
  def wallet!
    wallet || create_wallet!(balance: 0)
  end

  # Pays the one-time welcome bonus the first time the student signs in with a campus. Students
  # waiting for campus approval get it when an admin approves them (see #approve_campus!).
  # Safe to call on every login: the wallet row is locked and the bonus is only paid if the
  # wallet has never had one. The amount is config.x.welcome_credits (100; 0 in tests).
  def claim_welcome_credits!
    credits = Rails.configuration.x.welcome_credits.to_i
    return unless credits.positive? && tenant_id.present? && holds_credits?

    account = wallet!
    account.with_lock do
      next if account.ledger_entries.exists?(entry_type: "welcome_bonus")

      account.ledger_entries.create!(amount: credits, description: "Welcome bonus", entry_type: "welcome_bonus")
      account.update!(balance: account.balance + credits)
      AuditLog.record!("wallet.welcome_bonus", user: self, record: account, changes: { "credits" => credits })
    end
  end

  # Moves a pending student into the campus they asked for, then pays their welcome bonus.
  def approve_campus!(by:)
    campus = requested_tenant
    transaction do
      update!(tenant: campus, requested_tenant: nil)
      AuditLog.record!("campus.approved", user: by, record: self, changes: { "tenant_id" => [ nil, campus.id ] })
    end
    claim_welcome_credits!
  end

  def phone_verified?
    phone_number.present? && phone_verified_at.present?
  end

  def vip?
    tier == "vip"
  end

  # VIP is a student plan. Event organizers are student club leaders, so they can have it too;
  # merchants, moderators and admins run the app and never buy it.
  VIP_ROLES = %w[student organizer].freeze
  VIP_STUDENTS_ONLY_MESSAGE = "VIP is only for student accounts.".freeze

  def vip_eligible?
    role.in?(VIP_ROLES)
  end

  # Whether to show this user the VIP offers (eligible and not VIP yet).
  def can_go_vip?
    vip_eligible? && !vip?
  end

  # Pays for VIP from the wallet. Returns true on success, or false (changing nothing) for a VIP,
  # a staff account, or a student without enough credits.
  def upgrade_to_vip(ip_address:)
    return false if vip? || !vip_eligible? || wallet.nil? || wallet.balance < VIP_UPGRADE_COST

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

  # VIP paid by card through Stripe (see VipCardCheckout), so no credits move. Stripe can confirm
  # the same payment twice (the return page and the webhook), so an existing VIP is left as is.
  def upgrade_to_vip_by_card(stripe_session_id:, ip_address:)
    return false unless vip_eligible?

    with_lock do
      next if vip?

      update!(tier: "vip")
      AuditLog.create!(user: self, event: "user.tier_change", record_type: "User", record_id: id,
                       audited_changes: { "tier" => %w[free vip], "paid_with" => "card", "stripe_session" => stripe_session_id },
                       ip_address: ip_address)
    end

    true
  end

  def staff_role?
    role.in?(STAFF_ROLES)
  end

  # Students, organizers and merchants have a wallet they earn and spend from.
  def holds_credits?
    !role.in?(NO_CREDIT_ROLES)
  end

  # Admins can send any amount: no balance, fee or daily limit.
  def unlimited_credits?
    admin?
  end

  def can_send_credits?
    holds_credits? || unlimited_credits?
  end

  # The chip on the dashboard and profile: the plan for students, the role for staff.
  def plan_label
    return role_name if staff_role?

    vip? ? plan_name : "Free plan"
  end

  def plan_name
    vip? ? "NYU Violet VIP" : "Free"
  end

  def tier_label
    return role_name if staff_role?

    vip? ? "VIP" : tier.capitalize
  end
end
