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

  # Debits the wallet and records the redemption in one go, so a redemption can
  # never leave the ledger and the balance disagreeing.
  def self.redeem!(user:, merchant:, amount:)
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

      create!(user: user, merchant: merchant, kind: "redemption", amount: amount, status: "completed")
    end
  end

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
