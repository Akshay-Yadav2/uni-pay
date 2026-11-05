# The filter form on the admin audit log page. Keeps the date-range rule and
# the scope chaining out of the controller.
class AuditLogFilter
  include ActiveModel::Model
  include ActiveModel::Attributes

  attribute :event, :string
  attribute :email, :string
  attribute :from, :date
  attribute :to, :date

  validate :to_not_before_from

  def apply(scope)
    scope = scope.for_event(event) if event.present?
    scope = scope.for_email(email) if email.present?
    scope = scope.between(from || Date.new(1970, 1, 1), to || Date.current) if from || to
    scope
  end

  private

  def to_not_before_from
    return unless from && to && to < from

    errors.add(:base, "End date must be after start date")
  end
end
