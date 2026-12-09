# A campus admin changing someone's role, plan (Free or VIP) or shop, from the Edit user page
# or the API. Anything left out stays as it is. Admin accounts are never changed and nobody is
# made admin. VIP is a student plan, so a person who becomes staff moves to Free. Each change
# that actually happens is written to the audit log.
class AdminUserChange
  PERMITTED_ROLES = %w[student organizer merchant moderator].freeze
  ADMIN_LOCKED = "Role cannot be assigned or modified by campus administrators".freeze

  attr_reader :user, :error

  def initialize(user:, admin:, ip_address:, role: nil, tier: nil, merchant_id: nil)
    @user = user
    @admin = admin
    @ip_address = ip_address
    @role = role.to_s.presence
    @tier = tier.to_s.presence
    @merchant_id = merchant_id.to_s.presence
  end

  def call
    @error = problem
    return false if @error

    @before = { "role" => user.role, "tier" => user.tier, "merchant_id" => user.merchant_id, "shop" => user.merchant&.name }
    User.transaction do
      user.update!(role: new_role, tier: new_tier, merchant: new_merchant)
      log_changes
    end
    true
  end

  def role_changed?
    @before && @before["role"] != user.role
  end

  def tier_changed?
    @before && @before["tier"] != user.tier
  end

  def shop_changed?
    @before && @before["merchant_id"] != user.merchant_id
  end

  # What the admin sees after saving.
  def notice
    return "User role was successfully updated." if role_changed?
    return "#{user.display_name} is now on the #{user.vip? ? "VIP" : "Free"} plan." if tier_changed?
    return "#{user.display_name} now works at #{user.merchant&.name || "no shop"}." if shop_changed?

    "No changes for #{user.display_name}."
  end

  private

  def problem
    return ADMIN_LOCKED if user.admin? || @role == "admin"
    return "Role is not a permitted role" if @role && !PERMITTED_ROLES.include?(@role)
    return "Plan must be Free or VIP" if @tier && !User::TIERS.include?(@tier)
    return User::VIP_STUDENTS_ONLY_MESSAGE if turning_vip_on_for_staff?

    "Pick a shop on this campus." if @merchant_id && new_role == "merchant" && chosen_shop.nil?
  end

  def new_role
    @role || user.role
  end

  # Asking for VIP is only refused when it would make a staff account VIP. A VIP who is being made
  # staff arrives with "vip" still picked on the Edit page; they simply move to Free (see new_tier).
  def turning_vip_on_for_staff?
    @tier == "vip" && !user.vip? && !new_role.in?(User::VIP_ROLES)
  end

  # Staff never keep VIP, so becoming staff moves the person to the Free plan.
  def new_tier
    return "free" unless new_role.in?(User::VIP_ROLES)

    @tier || user.tier
  end

  # Only merchants work at a shop. Without a new choice a merchant keeps their current shop.
  def new_merchant
    return nil unless new_role == "merchant"

    @merchant_id ? chosen_shop : user.merchant
  end

  def chosen_shop
    @chosen_shop ||= Merchant.find_by(id: @merchant_id, tenant_id: user.tenant_id)
  end

  def log_changes
    if role_changed?
      AuditLog.create!(user: @admin, event: "role.changed", ip_address: @ip_address,
                       record_type: "User", record_id: user.id,
                       audited_changes: { "role" => [ @before["role"], user.role ] })
    end
    if tier_changed?
      AuditLog.create!(user: @admin, event: "user.tier_change", ip_address: @ip_address,
                       record_type: "User", record_id: user.id,
                       audited_changes: { "tier" => [ @before["tier"], user.tier ], "changed_by" => "admin" })
    end
    return unless shop_changed?

    AuditLog.create!(user: @admin, event: "user.shop_changed", ip_address: @ip_address,
                     record_type: "User", record_id: user.id,
                     audited_changes: { "shop" => [ @before["shop"], user.merchant&.name ] })
  end
end
