class SuppressedEmail < ApplicationRecord
  normalizes :address, with: ->(address) { address.strip.downcase }

  validates :address, presence: true, uniqueness: { case_sensitive: false }
  validates :suppressed_at, presence: true

  def self.suppressed?(address)
    exists?(address: address.to_s.strip.downcase)
  end
end
