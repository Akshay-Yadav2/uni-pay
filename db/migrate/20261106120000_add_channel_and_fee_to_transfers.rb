class AddChannelAndFeeToTransfers < ActiveRecord::Migration[8.1]
  def change
    add_column :transfers, :channel, :string, null: false, default: "standard"
    add_column :transfers, :fee, :integer, null: false, default: 0
  end
end
