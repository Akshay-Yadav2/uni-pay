class CreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :name
      t.string :email, null: false
      t.string :password_digest, null: false
      t.string :role, null: false, default: "student"
      t.string :tier, null: false, default: "free"

      t.timestamps
    end

    add_index :users, :email, unique: true
  end
end
