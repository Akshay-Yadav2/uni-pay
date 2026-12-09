# Undoes a disputed transfer: the credits and the fee go back to the sender, the transfer is
# marked reversed, the dispute resolved, and the admin's action lands in the audit log.
# Either all of that happens or none of it does.
class TransferReversal
  attr_reader :error

  def initialize(dispute, admin:, note:, ip_address:)
    @dispute = dispute
    @transfer = dispute.transfer
    @admin = admin
    @note = note.to_s.strip
    @ip_address = ip_address
  end

  def call
    @error = precondition_error
    return false if @error

    Transfer.transaction do
      sender_wallet, recipient_wallet = lock_wallets

      if recipient_wallet.balance < @transfer.amount
        @error = "Recipient balance is too low to reverse this transfer"
        raise ActiveRecord::Rollback
      end

      move_credits_back(sender_wallet, recipient_wallet)
      @transfer.update!(status: "reversed")
      @dispute.update!(status: "resolved", resolution_note: @note, resolved_by: @admin, resolved_at: Time.current)
      AuditLog.create!(user: @admin, event: "transaction.reversal", record_type: "Transfer", record_id: @transfer.id,
                       audited_changes: { "status" => %w[completed reversed] }, ip_address: @ip_address)
    end

    @error.nil?
  end

  private

  def precondition_error
    if @note.blank? then "Resolution note can't be blank"
    elsif @transfer.reversed? then "This transfer was already reversed"
    elsif !@dispute.open? then "This dispute is already closed"
    end
  end

  # Locks both wallets in id order so two reversals can't deadlock each other.
  def lock_wallets
    sender_wallet = @transfer.sender.wallet || @transfer.sender.create_wallet!(balance: 0)
    recipient_wallet = @transfer.recipient.wallet || @transfer.recipient.create_wallet!(balance: 0)
    [ sender_wallet, recipient_wallet ].sort_by(&:id).each(&:lock!)
    [ sender_wallet, recipient_wallet ]
  end

  def move_credits_back(sender_wallet, recipient_wallet)
    amount = @transfer.amount
    description = "Reversal of transfer #{@transfer.reference}"

    recipient_wallet.ledger_entries.create!(amount: -amount, description: description, entry_type: "reversal")
    recipient_wallet.update!(balance: recipient_wallet.balance - amount)
    # An admin's send never came out of their wallet, so there is nothing to hand back.
    return if @transfer.sender.unlimited_credits?

    sender_wallet.ledger_entries.create!(amount: amount, description: description, entry_type: "reversal")
    sender_wallet.update!(balance: sender_wallet.balance + amount)
    refund_fee(sender_wallet)
  end

  # The 2% fee came out of the sender's wallet, so a reversal hands it back too.
  def refund_fee(sender_wallet)
    return unless @transfer.fee.positive?

    sender_wallet.ledger_entries.create!(amount: @transfer.fee, description: "Fee refund for transfer #{@transfer.reference}",
                                         entry_type: "reversal")
    sender_wallet.update!(balance: sender_wallet.balance + @transfer.fee)
  end
end
