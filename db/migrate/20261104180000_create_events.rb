class CreateEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :events do |t|
      t.string :title, null: false
      t.text :description
      t.datetime :event_date
      t.integer :credit_amount, null: false, default: 10
      t.string :checkin_token, null: false
      t.datetime :checkin_closes_at, null: false

      t.timestamps
    end

    add_index :events, :checkin_token, unique: true
  end
end
