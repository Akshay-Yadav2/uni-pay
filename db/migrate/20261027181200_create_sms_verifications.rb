class CreateSmsVerifications < ActiveRecord::Migration[8.1]
  def change
    create_table :sms_verifications do |t|
      # FK is added once the transfers table lands in jk7425's send_credits branch.
      t.references :transfer, null: false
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
