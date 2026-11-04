class CreateLedgerEntries < ActiveRecord::Migration[8.1]
  def change
    create_table :ledger_entries do |t|
      t.references :wallet, null: false, foreign_key: true
      t.integer :amount, null: false
      t.string :description, null: false
      t.string :entry_type, null: false

      t.timestamps
    end

    add_index :ledger_entries, [ :wallet_id, :created_at ]
  end
end
