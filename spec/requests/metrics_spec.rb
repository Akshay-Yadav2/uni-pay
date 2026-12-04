require "rails_helper"

RSpec.describe "Merchant metrics dashboard", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let!(:merchant) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }
  let(:cashier) do
    User.create!(name: "Casey Cashier", email: "casey@nyu.edu", password: "password123",
                 role: "merchant", tenant: tenant, merchant: merchant)
  end
  let(:student) { User.create!(name: "Maya Student", email: "maya@nyu.edu", password: "password123", tenant: tenant) }

  def sign_in(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  def sale(amount, merchant: self.merchant, status: "completed", at: Time.current)
    Transaction.create!(user: student, merchant: merchant, kind: "redemption",
                        amount: amount, status: status, created_at: at)
  end

  describe "GET /metrics" do
    it "keeps the dashboard private from guests" do
      get metrics_path

      expect(response).to redirect_to(login_path)
    end

    it "turns students away" do
      sign_in(student)

      get metrics_path

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq("You are not authorized to access this page")
    end

    it "turns away merchant accounts that are not linked to a merchant" do
      sign_in(User.create!(email: "temp@nyu.edu", password: "password123", role: "merchant", tenant: tenant))

      get metrics_path

      expect(response).to redirect_to(root_path)
    end

    context "as merchant staff" do
      before { sign_in(cashier) }

      it "shows today's total income from completed sales" do
        sale(30)
        sale(20)

        get metrics_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Total income: 50 credits")
      end

      it "filters the income by the submitted date range" do
        sale(20, at: 3.days.ago)
        sale(40, at: 1.day.ago)
        sale(30)

        get metrics_path, params: { start_date: 1.day.ago.to_date.iso8601, end_date: Date.current.iso8601 }

        expect(response.body).to include("Total income: 70 credits")
      end

      it "can look back at a single past day" do
        sale(20, at: 3.days.ago)
        sale(30)

        get metrics_path, params: { start_date: 3.days.ago.to_date.iso8601, end_date: 3.days.ago.to_date.iso8601 }

        expect(response.body).to include("Total income: 20 credits")
      end

      it "offers a filter form with start and end dates" do
        get metrics_path

        expect(response.body).to include("Start Date")
        expect(response.body).to include("End Date")
        expect(response.body).to include("Filter")
      end

      it "shows the income day by day" do
        sale(20, at: 1.day.ago)
        sale(30)

        get metrics_path, params: { start_date: 1.day.ago.to_date.iso8601, end_date: Date.current.iso8601 }

        expect(response.body).to include("Income by day")
      end

      it "shows a zero total and a message when there are no sales" do
        get metrics_path

        expect(response.body).to include("Total income: 0 credits")
        expect(response.body).to include("No sales data available.")
      end

      it "does not show the no-sales message when there are sales" do
        sale(30)

        get metrics_path

        expect(response.body).not_to include("No sales data available.")
      end

      it "rejects an end date earlier than the start date" do
        sale(30)

        get metrics_path, params: { start_date: Date.current.iso8601, end_date: 3.days.ago.to_date.iso8601 }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("Invalid date range.")
        expect(response.body).not_to include("Total income")
      end

      it "rejects a date that cannot be read instead of crashing" do
        get metrics_path, params: { start_date: "not-a-date", end_date: Date.current.iso8601 }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("Invalid date range.")
      end

      it "never includes another merchant's sales" do
        sale(30)
        sale(70, merchant: Merchant.create!(tenant: tenant, name: "Campus Bookstore"))

        get metrics_path

        expect(response.body).to include("Total income: 30 credits")
      end

      it "lists today's sales with the student's name" do
        sale(30)

        get metrics_path

        expect(response.body).to include("Maya Student")
      end

      it "links to the checkout terminal and the dashboard from the navigation" do
        get metrics_path

        expect(response.body).to include("Checkout Terminal")
        expect(response.body).to include(metrics_path)
      end
    end

    it "does not show merchant links to students" do
      sign_in(student)

      get root_path

      expect(response.body).not_to include("Checkout Terminal")
    end
  end
end
