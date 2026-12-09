class RedemptionToken < ApplicationRecord
  class AlreadyRedeemed < StandardError; end
  # The code expired or the student replaced it before the shop entered it.
  class NoLongerValid < StandardError; end

  STATUSES = %w[unused redeemed cancelled].freeze
  CODE_FORMAT = /\A[A-Za-z0-9]+\z/

  # Pay in store codes: 8 characters without the look-alikes 0/O and 1/I, so a cashier can
  # type one the student reads out. Each one lasts 10 minutes.
  CODE_LENGTH = 8
  CODE_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789".chars.freeze
  VALID_FOR = 10.minutes

  belongs_to :user
  belongs_to :merchant, optional: true

  before_validation :assign_code, if: :new_record?

  validates :code, presence: true, uniqueness: true
  validates :amount, numericality: { only_integer: true, greater_than: 0 }
  validates :status, inclusion: { in: STATUSES }
  validate :within_balance, on: :issue

  scope :for_tenant, ->(tenant) { joins(:user).where(users: { tenant_id: tenant.id }) }

  def self.well_formed?(code)
    code.to_s.match?(CODE_FORMAT)
  end

  # Cashiers may type the code in lower case.
  def self.find_by_code(code)
    where("UPPER(code) = ?", code.to_s.upcase).first
  end

  # Makes a Pay in store code for the student. Returns the token: saved, or with errors
  # (in which case the student's older code is left alone). A new code cancels the older one.
  def self.issue(user:, amount:)
    token = new(user: user, amount: amount, expires_at: VALID_FOR.from_now)

    transaction do
      if token.valid?(:issue)
        where(user: user, status: "unused").update_all(status: "cancelled", updated_at: Time.current)
        token.save!(context: :issue)
      end
    end

    token
  end

  # The student's most recent code from the last few minutes, for the Pay in store page.
  def self.latest_for(user)
    where(user: user, created_at: (VALID_FOR + 5.minutes).ago..).order(created_at: :desc).first
  end

  def redeemed?
    status == "redeemed"
  end

  def cancelled?
    status == "cancelled"
  end

  def expired?
    expires_at.present? && expires_at <= Time.current
  end

  # Whether a shop can still take this code.
  def active?
    status == "unused" && !expired?
  end

  # Charges the student and finalizes the token in one database transaction,
  # so a token can never be spent without the wallet being debited (or vice versa).
  def redeem!(merchant:, cashier: nil)
    with_lock do
      raise AlreadyRedeemed if redeemed?
      raise NoLongerValid if cancelled? || expired?

      payment = ::Transaction.redeem!(user: user, merchant: merchant, amount: amount, cashier: cashier)
      update!(status: "redeemed", merchant: merchant, redeemed_at: Time.current)
      payment
    end
  end

  def self.generate_code
    loop do
      code = Array.new(CODE_LENGTH) { CODE_ALPHABET.sample(random: SecureRandom) }.join
      return code unless exists?(code: code)
    end
  end

  private

  def assign_code
    self.code = self.class.generate_code if code.blank?
  end

  def within_balance
    return unless user && amount.is_a?(Integer) && amount.positive?

    balance = user.wallet&.balance.to_i
    errors.add(:base, "You only have #{balance} credits") if amount > balance
  end
end
