# The original CreateSmsVerifications (20261027181200) can never run again: a
# later schema.rb dump omitted this table, so every fresh database loads that
# schema and marks the old version as already applied. Recreating it here with
# a version newer than the schema so it actually executes.
class CreateSmsVerifications < ActiveRecord::Migration[8.1]
  def change
    create_table :sms_verifications do |t|
      t.references :transfer, null: false, foreign_key: true
      t.string :code_digest, null: false
      t.string :phone_last_four, null: false
      t.integer :attempts, null: false, default: 0
      t.datetime :expires_at, null: false
      t.datetime :verified_at
      t.string :provider_sid

      t.timestamps
    end

    add_index :sms_verifications, :expires_at
  end
end
