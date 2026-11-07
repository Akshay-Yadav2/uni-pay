class CreateMarketplaceItems < ActiveRecord::Migration[8.1]
  def change
    create_table :marketplace_items do |t|
      t.references :tenant, null: false, foreign_key: true
      t.string :name, null: false
      t.integer :credit_cost, null: false
      t.string :required_tier
      t.boolean :listed, null: false, default: true

      t.timestamps
    end
  end
end
