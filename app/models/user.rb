class User < ApplicationRecord
  has_secure_password

  has_one :wallet, dependent: :destroy

  validates :email, presence: true, uniqueness: { case_sensitive: false }
  validates :tier, inclusion: { in: %w[free vip] }
  validates :role, inclusion: { in: %w[student organizer merchant admin] }
end
