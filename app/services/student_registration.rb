class StudentRegistration
  attr_reader :user

  def initialize(attributes)
    @user = User.new(attributes.except(:tenant_id))
    @user.requested_tenant = Tenant.find_by(id: attributes[:tenant_id])
  end

  def save
    user.valid?
    user.errors.add(:requested_tenant, "must be selected") if user.requested_tenant.nil?
    saved = user.errors.empty? && user.save
    # Receipts only go to a confirmed address, so ask the student to confirm it.
    DeliverEmailConfirmationJob.perform_later(user.id) if saved
    DeliverWelcomeEmailJob.perform_later(user.id) if saved
    saved
  end
end
