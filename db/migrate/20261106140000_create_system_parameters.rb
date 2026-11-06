class CreateSystemParameters < ActiveRecord::Migration[8.1]
  def change
    create_table :system_parameters do |t|
      t.string :key, null: false
      t.integer :value, null: false
      t.timestamps
    end

    add_index :system_parameters, :key, unique: true
  end
end
