# Which campus an admin is looking at on the admin pages and API: their own campus
# by default, any other campus by id, or every campus at once with "all".
# An admin with no campus of their own starts on every campus.
class CampusFilter
  ALL = "all".freeze

  attr_reader :tenant

  def initialize(param, default:)
    @tenant = param.to_s == ALL ? nil : Tenant.find_by(id: param.presence) || default
  end

  def all?
    tenant.nil?
  end

  # The value the campus picker submits for this choice.
  def value
    all? ? ALL : tenant.id.to_s
  end

  def label
    all? ? "All campuses" : tenant.name
  end

  def users(scope)
    all? ? scope : scope.where(tenant: tenant)
  end

  def campus_requests(scope)
    all? ? scope : scope.where(requested_tenant: tenant)
  end

  def wallets
    Wallet.campus_directory(tenant)
  end

  # Picker choices: every campus first, then each campus by name.
  def self.options
    [ [ "All campuses", ALL ] ] + Tenant.order(:name).map { |campus| [ campus.name, campus.id.to_s ] }
  end
end
