class CreatePhoneVerifications < ActiveRecord::Migration[8.1]
  def change
    create_table :phone_verifications do |t|
      t.references :user, null: false, foreign_key: true
      t.string :phone_number, null: false
      t.string :code_digest
      t.boolean :checked_by_provider, default: false, null: false
      t.string :provider_sid
      t.integer :attempts, default: 0, null: false
      t.datetime :expires_at, null: false
      t.datetime :verified_at
      t.timestamps
    end
    add_index :phone_verifications, [ :user_id, :created_at ]
  end
end
