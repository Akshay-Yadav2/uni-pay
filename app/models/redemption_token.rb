class RedemptionToken < ApplicationRecord
  STATUSES = %w[unused redeemed].freeze

  has_secure_token :code

  belongs_to :user
  belongs_to :merchant, optional: true

  validates :code, uniqueness: true
  validates :amount, numericality: { only_integer: true, greater_than: 0 }
  validates :status, inclusion: { in: STATUSES }

  def redeemed?
    status == "redeemed"
  end
end
