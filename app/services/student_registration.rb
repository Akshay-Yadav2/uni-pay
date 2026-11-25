class StudentRegistration
  attr_reader :user

  def initialize(attributes)
    @user = User.new(attributes.except(:tenant_id))
    @user.requested_tenant = Tenant.find_by(id: attributes[:tenant_id])
  end

  def save
    user.valid?
    user.errors.add(:requested_tenant, "must be selected") if user.requested_tenant.nil?
    user.errors.empty? && user.save
  end
end
