class CreateReceipts < ActiveRecord::Migration[8.1]
  def change
    create_table :receipts do |t|
      # FK is added once the transactions table exists.
      t.references :transaction, null: false
      t.string :recipient_email, null: false
      t.string :status, null: false, default: 'pending'
      t.string :provider_message_id
      t.text :error_message
      t.datetime :sent_at
      t.integer :resend_count, null: false, default: 0

      t.timestamps
    end

    add_index :receipts, %i[transaction_id status]
  end
end
