class CreatePaydropRequests < ActiveRecord::Migration[8.1]
  def change
    create_table :paydrop_requests do |t|
      t.references :sender, null: false, foreign_key: { to_table: :users }
      t.references :recipient, null: false, foreign_key: { to_table: :users }
      t.references :transfer, foreign_key: true
      t.integer :amount, null: false
      t.string :code, null: false
      t.integer :attempts, null: false, default: 0
      t.string :status, null: false, default: "pending"
      t.datetime :expires_at, null: false
      t.timestamps
    end
    add_index :paydrop_requests, [ :recipient_id, :status ]
  end
end
