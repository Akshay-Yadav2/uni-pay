class Transaction < ApplicationRecord
  class InsufficientCredits < StandardError; end

  KINDS = %w[redemption payment].freeze
  STATUSES = %w[pending completed failed].freeze

  belongs_to :user
  belongs_to :merchant
  has_many :receipts, foreign_key: :transaction_id, inverse_of: :payment_transaction, dependent: :destroy

  before_validation :assign_reference, on: :create

  scope :completed, -> { where(status: "completed") }

  validates :kind, inclusion: { in: KINDS }
  validates :status, inclusion: { in: STATUSES }
  validates :amount, numericality: { only_integer: true, greater_than: 0 }
  validates :reference, presence: true, uniqueness: true

  # The receipt template asks the transaction who the credits went to and which
  # tenant's clock to render the timestamp in.
  def counterparty_name
    merchant.name
  end

  def tenant
    user.tenant
  end

  # Debits the wallet, records the redemption and pays the shop in one go, so a redemption
  # can never leave the ledger and the balances disagreeing. The shop is paid into the wallet
  # of the staff account that took the payment (cashier), or else the shop's first staff account.
  def self.redeem!(user:, merchant:, amount:, cashier: nil)
    amount = amount.to_i
    wallet = user.wallet
    raise InsufficientCredits unless wallet && amount.positive? && wallet.balance >= amount

    transaction do
      wallet.lock!
      wallet.ledger_entries.create!(
        amount: -amount,
        description: "Redemption at #{merchant.name}",
        entry_type: "redemption"
      )
      wallet.update!(balance: wallet.balance - amount)

      payment = create!(user: user, merchant: merchant, kind: "redemption", amount: amount, status: "completed")
      pay_shop(payment, cashier)
      payment
    end
  end

  def self.pay_shop(payment, cashier)
    merchant = payment.merchant
    payee = cashier if cashier&.merchant_id == merchant.id
    payee ||= merchant.staff.order(:id).first
    return unless payee

    shop_wallet = payee.wallet!
    shop_wallet.lock!
    shop_wallet.ledger_entries.create!(amount: payment.amount, entry_type: "shop_sale",
                                       description: "Payment from #{payment.user.display_name} · #{payment.reference}")
    shop_wallet.update!(balance: shop_wallet.balance + payment.amount)
  end
  private_class_method :pay_shop

  def latest_receipt
    receipts.max_by(&:created_at)
  end

  def receipt_failed?
    latest_receipt&.status == "failed"
  end

  def receipt_sent?
    latest_receipt&.status == "sent"
  end

  def completed?
    status == "completed"
  end

  private

  def assign_reference
    self.reference ||= "NYU-#{SecureRandom.alphanumeric(10).upcase}"
  end
end
