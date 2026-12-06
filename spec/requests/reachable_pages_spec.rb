require "rails_helper"

# Pages that worked when you typed their address but had no button leading to them.
RSpec.describe "Reachable pages", type: :request do
  let(:tandon) { Tenant.create!(name: "NYU Tandon") }
  let(:cafe) { Merchant.create!(name: "Tandon Cafe", tenant: tandon) }

  def person(email, role: "student", **attrs)
    User.create!(name: email.split("@").first.titleize, email: email, password: "password123",
                 role: role, tenant: tandon, **attrs).tap { |user| user.create_wallet!(balance: 100) }
  end

  def sign_in(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  def links
    response.parsed_body.css("a").map { |a| a["href"] }
  end

  describe "events for organizers" do
    let(:organizer) { person("olivia@nyu.edu", role: "organizer") }
    let!(:mixer) do
      Event.create!(title: "Demo Day Mixer", tenant: tandon, event_date: 1.day.from_now,
                    checkin_closes_at: 2.days.from_now, credit_amount: 25)
    end
    let!(:elsewhere) do
      Event.create!(title: "Stern Social", tenant: Tenant.create!(name: "NYU Stern"), event_date: 1.day.from_now,
                    checkin_closes_at: 2.days.from_now)
    end

    it "lists the campus events with a link back to each QR code" do
      sign_in(organizer)
      get dashboard_path
      expect(links).to include(events_path)

      get events_path
      expect(response).to have_http_status(:ok)
      expect(links).to include(event_path(mixer), new_event_path)
      expect(response.body).not_to include("Stern Social")
    end

    it "keeps the list from students" do
      sign_in(person("sam@nyu.edu"))
      get events_path
      expect(response).to redirect_to(root_path)
    end
  end

  describe "reporting a problem with a transfer" do
    let(:sender) { person("sender@nyu.edu") }
    let(:recipient) { person("recipient@nyu.edu") }
    let!(:transfer) { Transfer.create!(sender: sender, recipient: recipient, amount: 10, status: "completed") }

    it "links each recent transfer on the wallet to the dispute form" do
      sign_in(sender)
      get wallet_path
      expect(links).to include(new_transfer_dispute_path(transfer))

      get new_transfer_dispute_path(transfer)
      expect(response).to have_http_status(:ok)
    end

    it "shows the dispute as open instead of offering a second one" do
      Dispute.create!(transfer: transfer, opened_by: sender, reason: "Wrong person")
      sign_in(recipient)
      get wallet_path
      expect(links).not_to include(new_transfer_dispute_path(transfer))
      expect(response.body).to include("Dispute open")
    end
  end

  describe "student wallets for admins" do
    let(:admin) { person("ada@nyu.edu", role: "admin") }
    let!(:student) { person("fiona@nyu.edu") }

    it "links from the nav and the user list to each wallet" do
      sign_in(admin)
      get admin_users_path
      expect(links).to include(admin_wallets_path, admin_wallet_path(student.wallet))

      get admin_wallet_path(student.wallet)
      expect(response).to have_http_status(:ok)
    end
  end

  describe "marketplace items from merchants" do
    let(:merchant) { person("marco@nyu.edu", role: "merchant", merchant: cafe) }

    it "lets a merchant add an item from the marketplace page" do
      sign_in(merchant)
      get marketplace_items_path
      expect(links).to include(new_marketplace_item_path)

      get new_marketplace_item_path
      expect(response).to have_http_status(:ok)

      expect {
        post marketplace_items_path, params: { marketplace_item: { name: "Bagel", credit_cost: 8, required_tier: "" } }
      }.to change { MarketplaceItem.where(tenant: tandon, name: "Bagel").count }.by(1)
    end

    it "keeps the add button from students" do
      sign_in(person("sam@nyu.edu"))
      get marketplace_items_path
      expect(links).not_to include(new_marketplace_item_path)
    end
  end
end
