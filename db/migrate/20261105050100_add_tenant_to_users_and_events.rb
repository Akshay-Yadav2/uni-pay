class AddTenantToUsersAndEvents < ActiveRecord::Migration[8.1]
  def change
    add_reference :users, :tenant, foreign_key: true
    add_reference :events, :tenant, foreign_key: true
  end
end
