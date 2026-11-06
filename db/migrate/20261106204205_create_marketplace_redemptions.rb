
class CreateMarketplaceRedemptions < ActiveRecord::Migration[8.1]
  def change
    create_table :marketplace_redemptions do |t|
      t.references :user, null: false, foreign_key: true
      t.references :marketplace_item, null: false, foreign_key: true
      t.integer :credits_spent, null: false

      t.timestamps
    end

    add_check_constraint :marketplace_redemptions,
      "credits_spent > 0",
      name: "credits_spent_must_be_positive"
  end
end
