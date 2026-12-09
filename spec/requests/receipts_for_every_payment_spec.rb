require "rails_helper"

# Receipts lists every payment, not only the ones taken at a shop's checkout terminal:
# marketplace rewards (with the QR code to collect them), money added by card and VIP.
RSpec.describe "Receipts for every payment", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon", time_zone: "America/New_York") }
  let(:student) do
    User.create!(name: "Ana Lopez", email: "al1234@nyu.edu", password: "password123", tier: "free", tenant: tenant)
  end
  let(:wallet) { student.create_wallet!(balance: 500) }
  let(:hoodie) { MarketplaceItem.create!(tenant: tenant, name: "NYU Hoodie", credit_cost: 120, required_tier: "free") }

  before do
    wallet
    post login_path, params: { email: student.email, password: "password123" }
  end

  def page_html
    Nokogiri::HTML(response.body)
  end

  def row_for(text)
    page_html.css("table.receipts-table tbody tr").find { |row| row.text.include?(text) }
  end

  it "lists a redeemed reward with the QR code to collect it" do
    redemption = MarketplaceRedemption.redeem!(user: student, marketplace_item: hoodie)

    get receipts_path

    row = row_for("NYU Hoodie")
    expect(row).to be_present
    expect(row.text.squish).to include("Marketplace reward", "120 credits")
    qr = row.at_css("details.reward-qr")
    expect(qr.at_css("summary").text.strip).to eq("View QR")
    expect(qr.at_css("img.reward-qr-image")["src"]).to eq(reward_pass_qr_path(token: redemption.pass_token))
  end

  it "lists money added by card" do
    wallet.add_card_top_up!(100, dollars: 10, stripe_session_id: "cs_test_receipts")

    get receipts_path

    expect(row_for("Added money by card ($10)").text.squish).to include("+100 credits", "Paid by card")
  end

  it "lists VIP bought with credits or by card" do
    student.update!(tier: "free")
    wallet.ledger_entries.create!(amount: -200, description: "VIP upgrade", entry_type: "vip_upgrade")
    AuditLog.create!(user: student, event: "user.tier_change", record_type: "User", record_id: student.id,
                     audited_changes: { "tier" => %w[free vip], "paid_with" => "card", "stripe_session" => "cs_vip" }, ip_address: "127.0.0.1")

    get receipts_path

    vip_rows = page_html.css("table.receipts-table tbody tr").select { |row| row.text.include?("NYU Violet VIP") }
    expect(vip_rows.map { |row| row.text.squish }).to contain_exactly(
      a_string_including("200 credits"), a_string_including("$1.99", "Paid by card")
    )
  end

  it "shows the newest payment first" do
    travel_to(2.days.ago) { wallet.add_card_top_up!(100, dollars: 10, stripe_session_id: "cs_old") }
    MarketplaceRedemption.redeem!(user: student, marketplace_item: hoodie)

    get receipts_path

    rows = page_html.css("table.receipts-table tbody tr").map { |row| row.text.squish }
    expect(rows.first).to include("NYU Hoodie")
    expect(rows.last).to include("Added money by card")
  end

  it "keeps shop payments with their Email receipt button" do
    merchant = Merchant.create!(tenant: tenant, name: "Tandon Cafe")
    Transaction.create!(user: student, merchant: merchant, kind: "redemption", amount: 20, status: "completed")

    get receipts_path

    row = row_for("Tandon Cafe")
    expect(row.text.squish).to include("Shop payment", "20 credits")
    expect(row.at_css("button, input[type=submit]")&.then { |b| b.text.presence || b["value"] }).to eq("Email receipt")
  end

  it "does not show another student's rewards" do
    other = User.create!(name: "Ben", email: "bn1@nyu.edu", password: "password123", tier: "free", tenant: tenant)
    other.create_wallet!(balance: 500)
    MarketplaceRedemption.redeem!(user: other, marketplace_item: hoodie)

    get receipts_path

    expect(response.body).not_to include("NYU Hoodie")
    expect(response.body).to include("No payments yet.")
  end
end
