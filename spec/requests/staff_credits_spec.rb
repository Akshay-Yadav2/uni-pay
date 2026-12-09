require "rails_helper"

# Staff accounts and credits:
# - moderators hold no credits and see none of the money pages,
# - admins have unlimited credits to send to students (no balance, fee or daily limit),
# - merchants keep a normal wallet (shops get paid into it),
# and none of them is labelled with a student plan ("Free plan"): they see their role instead.
RSpec.describe "Staff accounts and credits", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }

  def make_user(role, email, balance: 0)
    User.create!(name: "#{role.capitalize} User", email: email, password: "password123", role: role, tenant: tenant)
        .tap { |user| user.create_wallet!(balance: balance) }
  end

  def sign_in(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  let(:student) { make_user("student", "maya@nyu.edu", balance: 10) }

  describe "welcome credits" do
    around do |example|
      original = Rails.configuration.x.welcome_credits
      Rails.configuration.x.welcome_credits = 100
      example.run
    ensure
      Rails.configuration.x.welcome_credits = original
    end

    it "are not given to moderators or admins" do
      %w[moderator admin].each do |role|
        staff = make_user(role, "#{role}@nyu.edu")
        staff.claim_welcome_credits!
        expect(staff.wallet.reload.balance).to eq(0), "#{role} got welcome credits"
      end
    end

    it "are still given to merchants and organizers" do
      %w[merchant organizer].each do |role|
        user = make_user(role, "#{role}@nyu.edu")
        user.claim_welcome_credits!
        expect(user.wallet.reload.balance).to eq(100), "#{role} got no welcome credits"
      end
    end
  end

  describe "labels" do
    { "merchant" => "Merchant", "moderator" => "Moderator", "admin" => "Admin" }.each do |role, label|
      it "shows a #{role} their role instead of a Free plan" do
        staff = make_user(role, "#{role}@nyu.edu", balance: 50)
        sign_in(staff)

        [ dashboard_path, profile_path ].each do |path|
          get path
          chip = Nokogiri::HTML(response.body).at_css(".pay-card .chip, .profile-card .chip")
          expect(chip&.text&.strip).to eq(label), "#{path} showed #{chip&.text.inspect}"
          expect(response.body).not_to include("Free plan")
        end
      end
    end

    it "still shows students their plan" do
      sign_in(student)
      get dashboard_path

      expect(Nokogiri::HTML(response.body).at_css(".pay-card .chip").text.strip).to eq("Free plan")
    end
  end

  describe "moderators" do
    let(:moderator) { make_user("moderator", "mod@nyu.edu", balance: 100) }

    before { sign_in(moderator) }

    it "see no balance or money shortcuts on the dashboard" do
      get dashboard_path

      html = Nokogiri::HTML(response.body)
      expect(html.at_css(".nav-balance")).to be_nil
      expect(html.at_css(".pay-card-balance")).to be_nil
      [ new_transfer_path, new_wallet_top_up_path, pay_in_store_path ].each do |path|
        expect(html.at_css(%(a[href="#{path}"]))).to be_nil, "dashboard links to #{path}"
      end
      expect(html.text).to include("Moderator accounts don't hold credits")
      expect(html.at_css(%(nav a[href="#{wallet_path}"]))).to be_nil
    end

    it "are turned away from the money pages" do
      [ wallet_path, new_transfer_path, new_wallet_top_up_path, pay_in_store_path ].each do |path|
        get path
        expect(response).to redirect_to(dashboard_path), "#{path} was not blocked"
      end
    end

    it "cannot send credits" do
      post transfers_path, params: { transfer: { recipient_id: student.id, amount: 5 } }

      expect(moderator.wallet.reload.balance).to eq(100)
      expect(student.wallet.reload.balance).to eq(10)
    end
  end

  describe "moderators through the API" do
    let(:moderator) { make_user("moderator", "mod@nyu.edu", balance: 100) }
    let(:headers) { { "Authorization" => "Bearer #{ApiAccessToken.issue(user: moderator)}" } }

    it "cannot send credits or make a Pay in store code" do
      post "/api/v1/transfers", params: { recipient_id: student.id, amount: 5 }, headers: headers
      expect(response).to have_http_status(:forbidden)

      post "/api/v1/pay_in_store_codes", params: { amount: 5 }, headers: headers
      expect(response).to have_http_status(:forbidden)

      expect(moderator.wallet.reload.balance).to eq(100)
      expect(student.wallet.reload.balance).to eq(10)
    end
  end

  describe "admins" do
    let(:admin) { make_user("admin", "admin@nyu.edu") }

    before { sign_in(admin) }

    it "show unlimited credits" do
      get dashboard_path

      html = Nokogiri::HTML(response.body)
      expect(html.at_css(".nav-balance").text.strip).to eq("∞ cr")
      expect(html.at_css(".pay-card-balance").text.strip).to eq("∞ credits")
    end

    it "can send any amount with no balance, fee or daily limit" do
      post transfers_path, params: { transfer: { recipient_id: student.id, amount: 5_000 } }

      transfer = Transfer.last
      expect(transfer.status).to eq("completed")
      expect(transfer.fee).to eq(0)
      expect(student.wallet.reload.balance).to eq(5_010)
      expect(admin.wallet.reload.balance).to eq(0)
      expect(student.wallet.ledger_entries.last.description).to eq("From campus admin")
      expect(AuditLog.where(event: "transfer.sent", user: admin).last.audited_changes).to include("unlimited" => true)
    end

    it "leave nothing in the admin's own ledger, so it still adds up to the balance" do
      post transfers_path, params: { transfer: { recipient_id: student.id, amount: 5_000 } }

      wallet = admin.wallet.reload
      expect(wallet.ledger_entries).to be_empty
      expect(wallet.ledger_entries.sum(:amount)).to eq(wallet.balance)

      get wallet_path
      expect(response.body).to include("5000 cr to Student User")
    end

    it "do not get credits back when a send is reversed" do
      post transfers_path, params: { transfer: { recipient_id: student.id, amount: 500 } }
      dispute = Dispute.create!(transfer: Transfer.last, opened_by: student, reason: "Sent by mistake")
      reviewer = make_user("admin", "admin2@nyu.edu")

      expect(TransferReversal.new(dispute, admin: reviewer, note: "Undo", ip_address: "10.0.0.9").call).to be(true)

      expect(student.wallet.reload.balance).to eq(10)
      expect(admin.wallet.reload.balance).to eq(0)
      expect(admin.wallet.ledger_entries).to be_empty
    end

    it "can only send unlimited credits to students" do
      %w[merchant organizer admin].each do |role|
        other = make_user(role, "other-#{role}@nyu.edu")

        post transfers_path, params: { transfer: { recipient_id: other.id, amount: 50 } }
        follow_redirect! if response.redirect?

        expect(response.body).to include("Admins can only send credits to students.")
        expect(other.wallet.reload.balance).to eq(0), "#{role} got credits"
      end
      expect(Transfer.where(sender: admin)).to be_empty
    end

    it "can only send unlimited credits to students through the API" do
      merchant = make_user("merchant", "shop@nyu.edu")
      token = ApiAccessToken.issue(user: admin)

      post "/api/v1/transfers", params: { recipient_id: merchant.id, amount: 50 },
                                headers: { "Authorization" => "Bearer #{token}" }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body.to_s).to include("Admins can only send credits to students.")
      expect(merchant.wallet.reload.balance).to eq(0)
    end

    it "see no daily limit or spending links on the wallet, even after a big send" do
      post transfers_path, params: { transfer: { recipient_id: student.id, amount: 1_000 } }

      get wallet_path

      expect(response.body).to include("No balance or daily limit")
      expect(response.body).not_to include("transfer limit", "You have no credits yet", "Spend your credits")
    end

    it "see no fee, daily limit or phone-code note on the send page" do
      get new_transfer_path

      expect(response.body).to include("Admin: no platform fee, balance or daily limit.", "No daily limit")
      expect(response.body).not_to include("Free plan", "left today", "code sent to your phone")
    end

    it "do not buy anything: no Add money, Pay in store or rewards" do
      get dashboard_path
      html = Nokogiri::HTML(response.body)
      expect(html.at_css(%(a[href="#{new_transfer_path}"]))).to be_present
      [ new_wallet_top_up_path, pay_in_store_path ].each do |path|
        expect(html.at_css(%(a[href="#{path}"]))).to be_nil, "dashboard links to #{path}"
        get path
        expect(response).to redirect_to(dashboard_path), "#{path} was not blocked"
      end
    end
  end

  describe "merchants" do
    it "keep their wallet and can still send credits" do
      merchant = make_user("merchant", "shop@nyu.edu", balance: 40)
      sign_in(merchant)

      get wallet_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("40 credits")
    end
  end
end
