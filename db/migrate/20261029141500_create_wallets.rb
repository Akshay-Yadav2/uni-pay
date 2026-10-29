class CreateWallets < ActiveRecord::Migration[8.1]
  def change
    create_table :wallets do |t|
      # The users table comes from the sign-up/login feature. Once it is merged,
      # this can become t.references :user, foreign_key: true.
      t.integer :user_id, null: false
      t.integer :balance, null: false, default: 0

      t.timestamps
    end

    add_index :wallets, :user_id, unique: true
  end
end
