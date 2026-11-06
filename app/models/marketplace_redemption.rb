class MarketplaceRedemption < ApplicationRecord
  belongs_to :user
  belongs_to :marketplace_item

  validates :credits_spent, numericality: {
    only_integer: true,
    greater_than: 0
  }

  validates :marketplace_item_id,
    uniqueness: { scope: :user_id, message: "has already been redeemed by this user" }

  class InsufficientCredits < StandardError; end
  class UnavailableReward < StandardError; end
  class IneligibleReward < StandardError; end
  class AlreadyRedeemed < StandardError; end

  def self.redeem!(user:, marketplace_item:)
    raise UnavailableReward unless marketplace_item.listed?
    raise UnavailableReward unless marketplace_item.tenant_id == user.tenant_id
    raise IneligibleReward unless marketplace_item.available_to?(user)

    wallet = user.wallet
    raise InsufficientCredits unless wallet

    wallet.with_lock do
      if exists?(user: user, marketplace_item: marketplace_item)
        raise AlreadyRedeemed
      end

      raise InsufficientCredits if wallet.balance < marketplace_item.credit_cost

      credits = marketplace_item.credit_cost

      create!(
        user: user,
        marketplace_item: marketplace_item,
        credits_spent: credits
      )

      wallet.ledger_entries.create!(
        amount: -credits,
        description: "Marketplace redemption: #{marketplace_item.name}",
        entry_type: "redemption"
      )

      wallet.update!(balance: wallet.balance - credits)
    end

    find_by!(user: user, marketplace_item: marketplace_item)
  rescue ActiveRecord::RecordNotUnique
    raise AlreadyRedeemed
  end
end
