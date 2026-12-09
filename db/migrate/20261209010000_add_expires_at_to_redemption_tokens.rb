# Pay in store codes last 10 minutes. Older tokens have no expiry.
class AddExpiresAtToRedemptionTokens < ActiveRecord::Migration[8.1]
  def change
    add_column :redemption_tokens, :expires_at, :datetime
  end
end
