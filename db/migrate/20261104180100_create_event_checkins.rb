class CreateEventCheckins < ActiveRecord::Migration[8.1]
  def change
    create_table :event_checkins do |t|
      t.references :user, null: false, foreign_key: true
      t.references :event, null: false, foreign_key: true

      t.timestamps
    end

    add_index :event_checkins, [ :user_id, :event_id ], unique: true
  end
end
