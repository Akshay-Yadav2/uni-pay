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
        expect(flash[:notice]).to eq("Token successfully redeemed. 50 credits from Maya Student.")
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

    context "when the scan cannot be accepted" do
      before { sign_in(cashier) }

      it "rejects a token that was already redeemed" do
        token.update!(status: "redeemed", redeemed_at: 1.hour.ago)

        post merchant_checkout_path, params: { token_code: "VALID123" }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("Token already redeemed.")
        expect(wallet.reload.balance).to eq(200)
        expect(Transaction.count).to eq(0)
      end

      it "does not accept the same token twice" do
        post merchant_checkout_path, params: { token_code: "VALID123" }
        post merchant_checkout_path, params: { token_code: "VALID123" }

        expect(response.body).to include("Token already redeemed.")
        expect(wallet.reload.balance).to eq(150)
        expect(Transaction.count).to eq(1)
      end

      it "rejects an empty submission instead of crashing" do
        post merchant_checkout_path, params: { token_code: "" }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("Enter a token code.")
      end

      it "rejects a code made only of special characters" do
        post merchant_checkout_path, params: { token_code: "!!!###" }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("Invalid QR format.")
      end

      it "rejects a well-formed code that matches no token" do
        post merchant_checkout_path, params: { token_code: "NOSUCH999" }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("Token not found.")
      end

      it "does not accept a token held by a student of another campus" do
        abroad = User.create!(email: "ada@nyu.edu", password: "password123",
                              tenant: Tenant.create!(name: "NYU Abu Dhabi"))
        Wallet.create!(user: abroad, balance: 200)
        RedemptionToken.create!(user: abroad, code: "ABROAD1", amount: 50)

        post merchant_checkout_path, params: { token_code: "ABROAD1" }

        expect(response.body).to include("Token not found.")
        expect(abroad.wallet.reload.balance).to eq(200)
      end

      it "explains when the student cannot cover the token and leaves it unused" do
        wallet.update!(balance: 10)

        post merchant_checkout_path, params: { token_code: "VALID123" }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("Student does not have enough credits.")
        expect(token.reload).not_to be_redeemed
      end

      it "ignores spaces around the scanned code" do
        post merchant_checkout_path, params: { token_code: "  VALID123 " }

        expect(response).to redirect_to(new_merchant_checkout_path)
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
