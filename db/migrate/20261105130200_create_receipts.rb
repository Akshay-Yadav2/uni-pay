# Replaces 20261027184500, which can never run: a later schema.rb dump omitted
# this table while carrying a newer version, so every fresh database marks the
# old migration as applied without creating anything.
class CreateReceipts < ActiveRecord::Migration[8.1]
  def change
    create_table :receipts do |t|
      t.references :transaction, null: false, foreign_key: true
      t.string :recipient_email, null: false
      t.string :status, null: false, default: "pending"
      t.string :provider_message_id
      t.text :error_message
      t.datetime :sent_at
      t.integer :resend_count, null: false, default: 0

      t.timestamps
    end

    add_index :receipts, [ :transaction_id, :status ]
  end
end
