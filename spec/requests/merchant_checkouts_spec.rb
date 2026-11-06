require "rails_helper"

RSpec.describe "Merchant checkout terminal", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let!(:merchant) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }

  let(:cashier) do
    User.create!(name: "Casey Cashier", email: "casey@nyu.edu", password: "password123",
                 role: "merchant", tenant: tenant, merchant: merchant)
  end

  let(:student) do
    User.create!(name: "Maya Student", email: "maya@nyu.edu", password: "password123", tenant: tenant)
  end

  let!(:wallet) { Wallet.create!(user: student, balance: 200) }
  let!(:token) { RedemptionToken.create!(user: student, code: "VALID123", amount: 50) }

  def sign_in(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  describe "GET /merchant_checkout/new" do
    it "keeps the terminal private from guests" do
      get new_merchant_checkout_path

      expect(response).to redirect_to(login_path)
    end

    it "turns students away" do
      sign_in(student)

      get new_merchant_checkout_path

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq("You are not authorized to access this page")
    end

    it "turns away merchant accounts that are not linked to a merchant" do
      unlinked = User.create!(email: "temp@nyu.edu", password: "password123", role: "merchant", tenant: tenant)
      sign_in(unlinked)

      get new_merchant_checkout_path

      expect(response).to redirect_to(root_path)
    end

    it "shows the scanner form to merchant staff" do
      sign_in(cashier)

      get new_merchant_checkout_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Token Code")
      expect(response.body).to include("Process Token")
    end
  end

  describe "POST /merchant_checkout" do
    context "as merchant staff" do
      before { sign_in(cashier) }

      it "accepts a valid unused token and charges the student" do
        post merchant_checkout_path, params: { token_code: "VALID123" }

        expect(response).to redirect_to(new_merchant_checkout_path)
        expect(flash[:notice]).to eq("Token successfully redeemed.")
        expect(wallet.reload.balance).to eq(150)
      end

      it "marks the token as redeemed at this merchant" do
        post merchant_checkout_path, params: { token_code: "VALID123" }

        expect(token.reload).to be_redeemed
        expect(token.merchant).to eq(merchant)
      end

      it "records a completed transaction for the merchant" do
        post merchant_checkout_path, params: { token_code: "VALID123" }

        expect(Transaction.last).to have_attributes(
          user: student, merchant: merchant, amount: 50, status: "completed"
        )
      end
    end

    it "does not let guests process tokens" do
      post merchant_checkout_path, params: { token_code: "VALID123" }

      expect(response).to redirect_to(login_path)
      expect(wallet.reload.balance).to eq(200)
    end

    it "does not let students process tokens" do
      sign_in(student)

      post merchant_checkout_path, params: { token_code: "VALID123" }

      expect(response).to redirect_to(root_path)
      expect(wallet.reload.balance).to eq(200)
    end
  end
end
