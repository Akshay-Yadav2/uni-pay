class CreatePaydropPresences < ActiveRecord::Migration[8.1]
  def change
    create_table :paydrop_presences do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.decimal :latitude, precision: 9, scale: 6, null: false
      t.decimal :longitude, precision: 9, scale: 6, null: false
      t.datetime :last_seen_at, null: false
      t.timestamps
    end
    add_index :paydrop_presences, :last_seen_at
  end
end
