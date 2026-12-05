class AddStripeSessionIdToLedgerEntries < ActiveRecord::Migration[8.1]
  def change
    # Set on "Add money" entries so the same Stripe payment can only be credited once.
    add_column :ledger_entries, :stripe_session_id, :string
    add_index :ledger_entries, :stripe_session_id, unique: true
  end
end
