# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

[ "NYU Tandon", "NYU CAS", "NYU Stern", "NYU Abu Dhabi" ].each do |campus_name|
  Tenant.find_or_create_by!(name: campus_name)
end

# ---------------------------------------------------------------------------
# Demo data for local development and the class demo. Never runs in production.
# Every demo account uses the password "password123".
# ---------------------------------------------------------------------------
unless Rails.env.production?
  tandon = Tenant.find_by!(name: "NYU Tandon")
  tandon.update!(sms_verification_threshold: 300, time_zone: "America/New_York")

  cafe = Merchant.find_or_create_by!(name: "Tandon Cafe", tenant: tandon)

  demo_user = lambda do |email, name, role: "student", tier: "free", balance: 0, merchant: nil|
    user = User.find_or_initialize_by(email: email)
    if user.new_record?
      user.assign_attributes(name: name, password: "password123", role: role, tier: tier,
                             tenant: tandon, merchant: merchant)
      user.save!
      user.create_wallet!(balance: balance)
    end
    user
  end

  vip       = demo_user.call("vip.student@nyu.edu",  "Vera VIP",       tier: "vip", balance: 600)
  free      = demo_user.call("free.student@nyu.edu", "Fiona Free",     balance: 300)
  demo_user.call("abhi.student@nyu.edu", "Abhi Student", balance: 50)
  demo_user.call("organizer@nyu.edu",    "Olivia Organizer", role: "organizer")
  demo_user.call("merchant@nyu.edu",     "Marco Merchant", role: "merchant", merchant: cafe)
  demo_user.call("moderator@nyu.edu",    "Mia Moderator",  role: "moderator")
  demo_user.call("admin@nyu.edu",        "Ada Admin",      role: "admin")

  # A few past wallet entries so the history page has something to show.
  if vip.wallet.ledger_entries.none?
    [
      [ "Event: HackNYU check-in", 50, "event_credit", 4.days.ago ],
      [ "Transfer to Abhi Student", -20, "transfer_out", 3.days.ago ],
      [ "Transfer from Fiona Free", 30, "transfer_in", 2.days.ago ],
      [ "Marketplace: NYU Hoodie", -120, "redemption", 1.day.ago ]
    ].each do |description, amount, type, at|
      vip.wallet.ledger_entries.create!(description: description, amount: amount, entry_type: type, created_at: at)
    end
  end

  MarketplaceItem.find_or_create_by!(name: "NYU Hoodie", tenant: tandon) { |item| item.credit_cost = 120 }
  MarketplaceItem.find_or_create_by!(name: "Coffee voucher", tenant: tandon) { |item| item.credit_cost = 15 }
  MarketplaceItem.find_or_create_by!(name: "Violet gift card", tenant: tandon) do |item|
    item.credit_cost = 200
    item.required_tier = "vip"
  end

  # Past sales so the merchant metrics page has numbers.
  if cafe.transactions.none?
    [ 25, 15, 40 ].each { |amount| Transaction.create!(user: free, merchant: cafe, kind: "redemption", amount: amount, status: "completed") }
  end

  # An event that is open for check-in all week, for the QR code demo.
  Event.find_or_create_by!(title: "Demo Day Mixer", tenant: tandon) do |event|
    event.description = "Scan the QR code to earn credits."
    event.event_date = Time.current
    event.checkin_closes_at = 7.days.from_now
    event.credit_amount = 25
  end

  # A student token the merchant can scan at the checkout terminal.
  RedemptionToken.create!(user: free, amount: 20) unless RedemptionToken.exists?(user: free, status: "unused")

  puts "Demo data ready: log in as vip.student@nyu.edu, free.student@nyu.edu, organizer@nyu.edu, " \
       "merchant@nyu.edu, moderator@nyu.edu or admin@nyu.edu with password123" unless Rails.env.test?
end
