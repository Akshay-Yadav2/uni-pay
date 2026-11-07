class Merchant < ApplicationRecord
  belongs_to :tenant
  has_many :transactions, dependent: :restrict_with_error
  has_many :redemption_tokens, dependent: :nullify
  has_many :staff, class_name: "User", dependent: :nullify, inverse_of: :merchant

  validates :name, presence: true, uniqueness: { scope: :tenant_id, case_sensitive: false }
end
