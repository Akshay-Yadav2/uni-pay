# With Twilio Verify the app never sees the code, so there is no digest to keep.
class AddCheckedByProviderToSmsVerifications < ActiveRecord::Migration[8.1]
  def change
    add_column :sms_verifications, :checked_by_provider, :boolean, default: false, null: false
    change_column_null :sms_verifications, :code_digest, true
  end
end
