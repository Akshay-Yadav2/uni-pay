class AddApiTokenVersionToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :api_token_version, :integer, default: 0, null: false
  end
end
