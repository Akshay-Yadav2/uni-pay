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

    redemption = find_by!(user: user, marketplace_item: marketplace_item)
    DeliverRedemptionConfirmationJob.perform_later(redemption.id)
    redemption
  rescue ActiveRecord::RecordNotUnique
    raise AlreadyRedeemed
  end

  # The code in the QR of the confirmation email. It is signed, so it cannot be
  # guessed from an id or altered, and it never expires: a pass stays valid.
  def pass_token
    self.class.pass_verifier.generate(id, purpose: :reward_pass)
  end

  def self.find_by_pass_token(token)
    return if token.blank?

    id = pass_verifier.verified(token.to_s, purpose: :reward_pass)
    find_by(id: id) if id
  end

  def self.pass_verifier
    @pass_verifier ||= ActiveSupport::MessageVerifier.new(
      Rails.application.key_generator.generate_key("marketplace_redemption/pass"),
      digest: "SHA256", url_safe: true
    )
  end
end
