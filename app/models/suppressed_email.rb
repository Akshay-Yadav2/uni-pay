class SuppressedEmail < ApplicationRecord
  validates :address, presence: true, uniqueness: true

  def self.suppressed?(address)
    exists?(address: address)
  end
end
