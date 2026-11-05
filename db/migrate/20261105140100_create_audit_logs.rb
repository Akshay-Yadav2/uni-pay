class CreateAuditLogs < ActiveRecord::Migration[8.1]
  def change
    create_table :audit_logs do |t|
      t.references :user, foreign_key: true
      t.string :event, null: false
      t.string :ip_address
      t.json :audited_changes, null: false, default: {}

      t.timestamps
    end

    add_index :audit_logs, :event
  end
end
