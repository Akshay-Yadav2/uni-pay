class AddSmsVerificationThresholdToTenants < ActiveRecord::Migration[8.1]
  def change
    add_column :tenants, :sms_verification_threshold, :integer
  end
end
