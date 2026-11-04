class CreateDeliveryEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :delivery_events do |t|
      t.references :receipt
      t.string :provider_message_id, null: false
      t.string :event_type, null: false
      t.string :reason
      # json, not jsonb - the app is on SQLite.
      t.json :payload, null: false, default: {}

      t.timestamps
    end

    create_table :suppressed_emails do |t|
      t.string :address, null: false
      t.string :reason
      t.datetime :suppressed_at, null: false

      t.timestamps
    end

    add_index :delivery_events, :provider_message_id
    add_index :suppressed_emails, :address, unique: true

    add_column :receipts, :delivery_status, :string, null: false, default: 'unknown'
    add_column :receipts, :delivery_status_at, :datetime
  end
end
