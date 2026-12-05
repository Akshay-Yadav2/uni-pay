require "rails_helper"

# The redesigned student pages: the balance card on Home, list-style activity, filter pills,
# marketplace item cards and the Account settings list.
RSpec.describe "Redesigned student pages", type: :request do
  let(:tandon) { Tenant.create!(name: "NYU Tandon") }
  let(:student) { User.create!(name: "Fiona Free", email: "ff1000@nyu.edu", password: "password123", tenant: tandon) }

  def sign_in(user = student)
    post login_path, params: { email: user.email, password: "password123" }
  end

  def add_entry(wallet, description, amount, type, at)
    wallet.ledger_entries.create!(description: description, amount: amount, entry_type: type, created_at: at)
  end

  describe "Home" do
    it "shows the balance and plan on the NYU card with today's sending so far" do
      wallet = Wallet.create!(user: student, balance: 285)
      add_entry(wallet, "Transfer to Abhi", -30, "transfer_out", Time.current)
      sign_in

      get dashboard_path

      expect(response.body).to include('class="pay-card"', "285 credits", "Free plan", "30 of 50 sent today")
    end

    it "lists the three latest wallet entries, newest first" do
      wallet = Wallet.create!(user: student, balance: 100)
      add_entry(wallet, "Oldest entry", 10, "event_credit", 4.days.ago)
      add_entry(wallet, "Third entry", 10, "event_credit", 3.days.ago)
      add_entry(wallet, "Second entry", -5, "redemption", 2.days.ago)
      add_entry(wallet, "Newest entry", 5, "transfer_in", 1.day.ago)
      sign_in

      get dashboard_path

      body = response.body
      expect(body).to include("Newest entry", "Second entry", "Third entry")
      expect(body).not_to include("Oldest entry")
      expect(body.index("Newest entry")).to be < body.index("Third entry")
    end

    it "points a Free student at the VIP plans" do
      sign_in

      get dashboard_path

      expect(response.body).to include('class="vip-banner"', %(href="#{membership_path}"))
    end

    it "does not show the VIP banner to a VIP" do
      student.update!(tier: "vip")
      sign_in

      get dashboard_path

      expect(response.body).not_to include('class="vip-banner"')
    end
  end

  describe "Wallet" do
    it "lets the student send credits from the wallet" do
      sign_in

      get wallet_path

      expect(response.body).to include(%(href="#{new_transfer_path}"))
    end

    it "marks money coming in and going out so the list can color it" do
      wallet = Wallet.create!(user: student, balance: 100)
      add_entry(wallet, "Transfer from Vera", 30, "transfer_in", 1.day.ago)
      add_entry(wallet, "Coffee voucher", -15, "redemption", 2.hours.ago)
      sign_in

      get wallet_path

      expect(response.body).to include('<tr class="ledger-entry" data-direction="in"', '<tr class="ledger-entry" data-direction="out"')
    end
  end

  describe "Transaction history" do
    it "filters with pills that link to each type and mark the one in use" do
      Wallet.create!(user: student, balance: 0)
      sign_in

      get wallet_transactions_path, params: { type: "sent" }

      expect(response.body).to include(%(href="#{wallet_transactions_path(type: "received")}"))
      expect(response.body).to match(%r{<a aria-current="true"[^>]*href="#{Regexp.escape(wallet_transactions_path(type: "sent"))}"})
    end
  end

  describe "Marketplace" do
    it "shows items as cards and labels the ones locked to VIP" do
      MarketplaceItem.create!(name: "Coffee voucher", credit_cost: 15, tenant: tandon)
      MarketplaceItem.create!(name: "Violet gift card", credit_cost: 200, tenant: tandon, required_tier: "vip")
      Wallet.create!(user: student, balance: 100)
      sign_in

      get marketplace_items_path

      expect(response.body.scan('class="item-card"').size).to eq(2)
      expect(response.body).to include("VIP only")
    end

    it "filters by tier with pills" do
      sign_in

      get marketplace_items_path

      expect(response.body).to include(%(href="#{marketplace_items_path(tier: "vip")}"))
    end
  end

  describe "Account" do
    it "shows the student's initials, plan and every account page in one list" do
      sign_in

      get profile_path

      expect(response.body).to include('class="avatar avatar-lg"', ">FF<", "Free plan")
      expect(response.body).to include(%(href="#{membership_path}"), %(href="#{receipts_path}"), %(href="#{edit_profile_path}"))
      expect(response.body).to include("Not verified yet")
    end

    it "has a log out button on the page for phones" do
      sign_in

      get profile_path

      expect(response.body).to include('class="account-logout"')
    end
  end

  describe "Send credits" do
    it "shows the balance and what is left to send today before sending" do
      Wallet.create!(user: student, balance: 285)
      sign_in

      get new_transfer_path

      expect(response.body).to include("Available", "285 credits", "50 of 50 left today")
    end
  end
end
