class Tenant < ApplicationRecord
  has_many :users, dependent: :nullify
  has_many :events, dependent: :nullify

  validates :name, presence: true, uniqueness: { case_sensitive: false }
end
