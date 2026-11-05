class Transaction < ApplicationRecord
  KINDS = %w[redemption payment].freeze
  STATUSES = %w[pending completed failed].freeze

  belongs_to :user
  belongs_to :merchant
  has_many :receipts, foreign_key: :transaction_id, inverse_of: :payment_transaction, dependent: :destroy

  before_validation :assign_reference, on: :create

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

  def completed?
    status == "completed"
  end

  private

  def assign_reference
    self.reference ||= "NYU-#{SecureRandom.alphanumeric(10).upcase}"
  end
end
