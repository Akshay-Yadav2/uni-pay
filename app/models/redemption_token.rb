class RedemptionToken < ApplicationRecord
  class AlreadyRedeemed < StandardError; end

  STATUSES = %w[unused redeemed].freeze
  CODE_FORMAT = /\A[A-Za-z0-9]+\z/

  has_secure_token :code

  belongs_to :user
  belongs_to :merchant, optional: true

  validates :code, uniqueness: true
  validates :amount, numericality: { only_integer: true, greater_than: 0 }
  validates :status, inclusion: { in: STATUSES }

  scope :for_tenant, ->(tenant) { joins(:user).where(users: { tenant_id: tenant.id }) }

  def self.well_formed?(code)
    code.to_s.match?(CODE_FORMAT)
  end

  def redeemed?
    status == "redeemed"
  end

  # Charges the student and finalizes the token in one database transaction,
  # so a token can never be spent without the wallet being debited (or vice versa).
  def redeem!(merchant:)
    with_lock do
      raise AlreadyRedeemed if redeemed?

      payment = ::Transaction.redeem!(user: user, merchant: merchant, amount: amount)
      update!(status: "redeemed", merchant: merchant, redeemed_at: Time.current)
      payment
    end
  end
end
