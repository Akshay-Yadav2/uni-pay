class AddPhoneToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :phone_number, :string
    add_column :users, :phone_verified_at, :datetime
  end
end
