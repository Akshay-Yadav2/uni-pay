
class MarketplaceItem < ApplicationRecord
  belongs_to :tenant
  has_many :marketplace_redemptions, dependent: :destroy

  validates :name, presence: true
  validates :credit_cost, numericality: { only_integer: true, greater_than: 0 }
  validates :required_tier, inclusion: { in: User::TIERS }, allow_nil: true

  # Listing pictures are links, not uploads: Heroku wipes uploaded files on every restart.
  normalizes :image_url, with: ->(url) { url.strip.presence }
  validates :image_url, format: { with: %r{\Ahttps?://\S+\z}i, message: "must be a link starting with http:// or https://" },
                        allow_nil: true

  def available_to?(user)
    return true if required_tier.nil?

    User::TIERS.index(user.tier) >= User::TIERS.index(required_tier)
  end
end
