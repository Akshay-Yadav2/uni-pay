class AddUniqueIndexToMarketplaceRedemptions < ActiveRecord::Migration[8.1]
  def change
    add_index :marketplace_redemptions,
      [ :user_id, :marketplace_item_id ],
      unique: true,
      name: "index_unique_marketplace_redemptions_per_user_item"
  end
end
