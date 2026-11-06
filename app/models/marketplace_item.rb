class MarketplaceItem < ApplicationRecord
  belongs_to :tenant

  validates :name, presence: true
  validates :credit_cost, numericality: { only_integer: true, greater_than: 0 }
  validates :required_tier, inclusion: { in: User::TIERS }, allow_nil: true
end