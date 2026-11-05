# The audit_logs table came in with the SendGrid webhook work. The admin viewer also
# needs to know which record an entry is about, and lists entries by time.
class AddRecordToAuditLogs < ActiveRecord::Migration[8.1]
  def change
    add_column :audit_logs, :record_type, :string
    add_column :audit_logs, :record_id, :integer
    add_index :audit_logs, [ :record_type, :record_id ]
    add_index :audit_logs, :created_at
  end
end
