# One page of a wallet's ledger entries for the history page, optionally
# filtered by type ("sent", "received", "event_credit").
class TransactionHistory
  PER_PAGE = 25

  attr_reader :filter, :page

  def initialize(wallet, filter: nil, page: 1)
    @wallet = wallet
    @filter = filter
    @page = [ page.to_i, 1 ].max
  end

  def entries
    matching.newest_first.offset((page - 1) * PER_PAGE).limit(PER_PAGE)
  end

  def any_entries?
    @wallet.ledger_entries.exists?
  end

  def previous_page
    page - 1 if page > 1
  end

  def next_page
    page + 1 if matching.count > page * PER_PAGE
  end

  private

  def matching
    @wallet.ledger_entries.of_type(filter)
  end
end
