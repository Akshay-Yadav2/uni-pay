class Merchant < ApplicationRecord
  belongs_to :tenant
  has_many :transactions, dependent: :restrict_with_error

  validates :name, presence: true, uniqueness: { scope: :tenant_id, case_sensitive: false }
end
