class CreateTransactions < ActiveRecord::Migration[8.1]
  def change
    create_table :transactions do |t|
      t.references :user, null: false, foreign_key: true
      t.references :merchant, null: false, foreign_key: true
      t.string :kind, null: false
      t.integer :amount, null: false
      t.string :status, null: false, default: "pending"
      t.string :reference, null: false

      t.timestamps
    end

    add_index :transactions, :reference, unique: true
  end
end
