class AddRequestedTenantToUsers < ActiveRecord::Migration[8.1]
  def change
    add_reference :users, :requested_tenant, foreign_key: { to_table: :tenants }
  end
end
