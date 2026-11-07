class CreateRedemptionTokens < ActiveRecord::Migration[8.1]
  def change
    create_table :redemption_tokens do |t|
      t.references :user, null: false, foreign_key: true
      t.references :merchant, foreign_key: true
      t.string :code, null: false
      t.integer :amount, null: false
      t.string :status, null: false, default: "unused"
      t.datetime :redeemed_at

      t.timestamps
    end

    add_index :redemption_tokens, :code, unique: true
  end
end
