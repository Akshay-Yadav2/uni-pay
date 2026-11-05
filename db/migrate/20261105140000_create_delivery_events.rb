# Replaces 20261027190400, which could never run: a later schema.rb dump omitted
# these tables while carrying a newer version number, so the old migration was
# marked applied on every fresh database without creating anything.
class CreateDeliveryEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :delivery_events do |t|
      t.references :receipt, foreign_key: true
      t.string :provider_message_id, null: false
      t.string :event_type, null: false
      t.string :reason
      t.datetime :occurred_at, null: false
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

    add_column :receipts, :delivery_status, :string, null: false, default: "unknown"
    add_column :receipts, :delivery_status_at, :datetime
  end
end
