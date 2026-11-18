# Per-request values that code outside controllers (models, services) can read.
class Current < ActiveSupport::CurrentAttributes
  attribute :ip_address
end
