class AddMerchantToUsers < ActiveRecord::Migration[8.1]
  def change
    add_reference :users, :merchant, foreign_key: true
  end
end
