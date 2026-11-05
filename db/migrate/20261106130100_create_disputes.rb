class CreateDisputes < ActiveRecord::Migration[8.1]
  def change
    create_table :disputes do |t|
      t.references :transfer, null: false, foreign_key: true
      t.references :opened_by, null: false, foreign_key: { to_table: :users }
      t.references :resolved_by, foreign_key: { to_table: :users }
      t.text :reason, null: false
      t.string :status, null: false, default: "open"
      t.text :resolution_note
      t.datetime :resolved_at
      t.timestamps
    end
    # Backs up the model check: at most one open dispute per transfer.
    add_index :disputes, :transfer_id, unique: true, where: "status = 'open'", name: "index_disputes_one_open_per_transfer"
  end
end
