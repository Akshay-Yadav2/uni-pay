class Tenant < ApplicationRecord
  has_many :users, dependent: :nullify
  has_many :campus_requests, class_name: "User", foreign_key: :requested_tenant_id,
           dependent: :restrict_with_error, inverse_of: :requested_tenant
  has_many :events, dependent: :nullify

  validates :name, presence: true, uniqueness: { case_sensitive: false }
end
