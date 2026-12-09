# Every payment a student has made, newest first, for the receipts page:
# shop payments at a checkout terminal, marketplace rewards, money added by card and VIP.
class PaymentHistory
  # kind is :shop, :reward or :card_top_up / :vip. record is the Transaction (shop) or
  # MarketplaceRedemption (reward) the row belongs to, when there is one.
  Item = Struct.new(:kind, :at, :title, :detail, :amount, :status, :record, keyword_init: true)

  def initialize(user)
    @user = user
  end

  def items
    (shop_payments + rewards + card_top_ups + vip_with_credits + vip_by_card).sort_by(&:at).reverse
  end

  private

  def shop_payments
    @user.transactions.includes(:merchant, :receipts).map do |payment|
      Item.new(kind: :shop, at: payment.created_at, title: payment.merchant.name, detail: "Shop payment",
               amount: "#{payment.amount} credits", record: payment)
    end
  end

  def rewards
    @user.marketplace_redemptions.includes(:marketplace_item).map do |redemption|
      Item.new(kind: :reward, at: redemption.created_at, title: redemption.marketplace_item.name,
               detail: "Marketplace reward", amount: "#{redemption.credits_spent} credits",
               status: "Ready to collect", record: redemption)
    end
  end

  def card_top_ups
    ledger_entries("card_top_up").map do |entry|
      Item.new(kind: :card_top_up, at: entry.created_at, title: entry.description, detail: "Wallet top-up",
               amount: "+#{entry.amount} credits", status: "Paid by card")
    end
  end

  def vip_with_credits
    ledger_entries("vip_upgrade").map do |entry|
      Item.new(kind: :vip, at: entry.created_at, title: "NYU Violet VIP", detail: "Membership",
               amount: "#{-entry.amount} credits", status: "Paid with credits")
    end
  end

  # VIP bought by card leaves no wallet entry (no credits move), only the audit record of the change.
  def vip_by_card
    AuditLog.where(user: @user, event: "user.tier_change").select { |log| log.audited_changes["paid_with"] == "card" }.map do |log|
      Item.new(kind: :vip, at: log.created_at, title: "NYU Violet VIP", detail: "Membership",
               amount: format("$%.2f", VipCardCheckout::PRICE_CENTS / 100.0), status: "Paid by card")
    end
  end

  def ledger_entries(type)
    return [] unless @user.wallet

    @user.wallet.ledger_entries.where(entry_type: type)
  end
end
