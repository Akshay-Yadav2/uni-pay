class AddReferenceToTransfers < ActiveRecord::Migration[8.1]
  def change
    add_column :transfers, :reference, :string
    add_index :transfers, :reference, unique: true
  end
end
