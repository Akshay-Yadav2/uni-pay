module ApplicationHelper
  # The four main tabs and the controllers that count as being "in" each one.
  NAV_TABS = {
    home: { label: "Home", controllers: %w[dashboards] },
    wallet: { label: "Wallet", controllers: %w[wallets top_ups transfers transactions ledger_entries paydrop paydrop_requests sms_verifications] },
    campus: { label: "Campus", controllers: %w[marketplace_items redemptions receipts events checkins] },
    account: { label: "Account", controllers: %w[profiles memberships phone_verifications] }
  }.freeze

  NAV_ICONS = {
    home: '<path d="M3 11l9-8 9 8v9a1 1 0 01-1 1h-5v-6H9v6H4a1 1 0 01-1-1z"/>',
    wallet: '<rect x="3" y="6" width="18" height="14" rx="3"/><path d="M3 10h18M16 15h2"/>',
    campus: '<path d="M4 21V10l8-6 8 6v11"/><path d="M9 21v-6h6v6"/>',
    account: '<circle cx="12" cy="8" r="4"/><path d="M4 21c1.5-4 4.5-6 8-6s6.5 2 8 6"/>'
  }.freeze

  def nav_tab(key, path)
    tab = NAV_TABS.fetch(key)
    current = tab[:controllers].include?(controller_name)
    link_to path, aria: { current: (current ? "page" : nil) }, class: "tab" do
      safe_join([ nav_icon(key), tag.span(tab[:label]) ])
    end
  end

  # "Fiona Free" -> "FF", for the round avatar. Falls back to the email's first letter.
  def initials(user)
    words = user.name.to_s.split
    letters = words.any? ? words.first(2).map { |word| word[0] } : [ user.email.to_s[0] ]
    letters.join.upcase
  end

  # Whether a wallet entry added credits or took them away, so the list can color it.
  def entry_direction(entry)
    entry.amount.negative? ? "out" : "in"
  end

  def nav_icon(key)
    tag.svg(NAV_ICONS.fetch(key).html_safe, class: "tab-icon", viewBox: "0 0 24 24", fill: "none",
            stroke: "currentColor", "stroke-width": 2, "stroke-linecap": "round", "stroke-linejoin": "round",
            aria: { hidden: true })
  end
end
