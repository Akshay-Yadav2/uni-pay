require "rails_helper"

RSpec.describe "Disputes", type: :request do
  let(:akshay) { User.create!(name: "Akshay Yadav", email: "ay3417@nyu.edu", password: "password123", tier: "vip") }
  let(:maya) { User.create!(name: "Maya Rao", email: "mr1234@nyu.edu", password: "password123") }
  let(:fred) { User.create!(name: "Free Fred", email: "ff9999@nyu.edu", password: "password123") }
  let(:admin) { User.create!(name: "Ada Admin", email: "admin@nyu.edu", password: "password123", role: "admin") }
  let(:moderator) { User.create!(name: "Mia Moderator", email: "mod@nyu.edu", password: "password123", role: "moderator") }
  let(:merchant) { User.create!(name: "Mo Merchant", email: "merchant@nyu.edu", password: "password123", role: "merchant") }
  let!(:transfer) { Transfer.create!(sender: akshay, recipient: maya, amount: 25, status: "completed", reference: "T-1001") }

  before do
    akshay.create_wallet!(balance: 200)
    maya.create_wallet!(balance: 50)
  end

  def sign_in_as(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  def open_dispute!
    Dispute.create!(transfer: transfer, opened_by: akshay, reason: "Sent to the wrong person")
  end

  describe "student side" do
    it "sends signed out visitors to the login page" do
      get new_transfer_dispute_path(transfer)
      expect(response).to redirect_to(login_path)
    end

    it "opens a dispute on the student's own transfer" do
      sign_in_as(akshay)
      expect do
        post transfer_disputes_path(transfer), params: { dispute: { reason: "Sent to the wrong person" } }
      end.to change(Dispute, :count).by(1)
      follow_redirect!
      expect(response.body).to include("Dispute opened for transfer T-1001")
    end

    it "shows the error when the reason is blank" do
      sign_in_as(akshay)
      post transfer_disputes_path(transfer), params: { dispute: { reason: "" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Reason can&#39;t be blank")
    end

    it "keeps other students away from the dispute form" do
      sign_in_as(fred)
      get new_transfer_dispute_path(transfer)
      expect(response).to redirect_to(wallet_path)
      expect(flash[:alert]).to eq("You can only dispute your own transfers")
    end
  end

  describe "admin side" do
    it "lists open disputes for admins" do
      open_dispute!
      sign_in_as(admin)
      get admin_disputes_path
      expect(response.body).to include('id="open-disputes"', "T-1001", "Sent to the wrong person")
    end

    [ :akshay, :merchant ].each do |who|
      it "turns away a #{who} and logs the attempt" do
        user = send(who)
        sign_in_as(user)
        get admin_disputes_path
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq("You are not authorized to access this page")
        expect(AuditLog.where(event: "authorization.denied", user: user)).to exist
      end
    end

    it "reverses a transfer" do
      dispute = open_dispute!
      sign_in_as(admin)
      post reverse_admin_dispute_path(dispute), params: { resolution_note: "Wrong recipient" }
      expect(response).to redirect_to(admin_disputes_path)
      expect(flash[:notice]).to eq("Transfer T-1001 reversed")
      expect(akshay.wallet.reload.balance).to eq(225)
    end

    it "shows why a reversal failed" do
      dispute = open_dispute!
      maya.wallet.update!(balance: 10)
      sign_in_as(admin)
      post reverse_admin_dispute_path(dispute), params: { resolution_note: "Wrong recipient" }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Recipient balance is too low to reverse this transfer")
    end

    it "rejects a dispute" do
      dispute = open_dispute!
      sign_in_as(admin)
      post reject_admin_dispute_path(dispute), params: { resolution_note: "The recipient was correct" }
      expect(flash[:notice]).to eq("Dispute for transfer T-1001 rejected")
      expect(dispute.reload.status).to eq("rejected")
    end

    it "shows a reversed transfer without a reverse button" do
      transfer.update!(status: "reversed")
      sign_in_as(admin)
      get admin_transfer_path(transfer)
      expect(response.body).to include("This transfer was reversed")
      expect(response.body).not_to include("Reverse transaction")
    end
  end

  describe "dispute history" do
    def decided_dispute!(on:, status:, note:, at:)
      dispute = Dispute.create!(transfer: on, opened_by: on.sender, reason: "Please check this")
      dispute.update!(status: status, resolution_note: note, resolved_by: admin, resolved_at: at)
      dispute
    end

    let(:other_transfer) { Transfer.create!(sender: maya, recipient: akshay, amount: 10, status: "completed", reference: "T-1002") }

    def history_rows
      Nokogiri::HTML(response.body).css("#dispute-history tbody tr").map { |row| row.text.squish }
    end

    [ :admin, :moderator ].each do |who|
      it "shows decided disputes to #{who == :admin ? 'an admin' : 'a moderator'}, newest decision first" do
        decided_dispute!(on: transfer, status: "resolved", note: "Wrong recipient", at: 2.days.ago)
        decided_dispute!(on: other_transfer, status: "rejected", note: "The recipient was correct", at: 1.hour.ago)
        sign_in_as(send(who))

        get admin_disputes_path

        expect(history_rows.size).to eq(2)
        expect(history_rows.first).to include("T-1002", "Rejected", "admin@nyu.edu", "The recipient was correct")
        expect(history_rows.last).to include("T-1001", "Reversed", "admin@nyu.edu", "Wrong recipient")
      end
    end

    it "keeps open disputes out of the history" do
      open_dispute!
      sign_in_as(moderator)

      get admin_disputes_path

      expect(history_rows).to be_empty
      expect(response.body).to include("No decided disputes yet")
    end

    it "lets a moderator open a decided dispute and read the decision" do
      dispute = decided_dispute!(on: transfer, status: "rejected", note: "The recipient was correct", at: 1.hour.ago)
      sign_in_as(moderator)

      get admin_dispute_path(dispute)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("This dispute was rejected: The recipient was correct")
    end
  end

  describe "moderator side" do
    it "lists open disputes and links to them from the nav" do
      open_dispute!
      sign_in_as(moderator)
      get admin_disputes_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('id="open-disputes"', "T-1001", ">Disputes</a>")
    end

    it "reverses a transfer and the audit log names the moderator" do
      dispute = open_dispute!
      sign_in_as(moderator)
      post reverse_admin_dispute_path(dispute), params: { resolution_note: "Wrong recipient" }
      expect(flash[:notice]).to eq("Transfer T-1001 reversed")
      expect(akshay.wallet.reload.balance).to eq(225)
      expect(dispute.reload.resolved_by).to eq(moderator)
      expect(AuditLog.where(event: "transaction.reversal", user: moderator)).to exist
    end

    it "rejects a dispute" do
      dispute = open_dispute!
      sign_in_as(moderator)
      post reject_admin_dispute_path(dispute), params: { resolution_note: "The recipient was correct" }
      expect(dispute.reload.status).to eq("rejected")
    end

    it "can look at a disputed transfer" do
      sign_in_as(moderator)
      get admin_transfer_path(transfer)
      expect(response).to have_http_status(:ok)
    end

    it "is kept out of the other admin pages" do
      sign_in_as(moderator)
      [ admin_audit_logs_path, admin_users_path, admin_tenants_path, edit_admin_system_parameters_path ].each do |path|
        get path
        expect(response).to redirect_to(root_path)
      end
      expect(AuditLog.where(event: "authorization.denied", user: moderator).count).to eq(4)
    end
  end
end
