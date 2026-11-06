require "rails_helper"

RSpec.describe MerchantIncomeReport do
  let(:tenant) { Tenant.create!(name: "NYU Tandon", time_zone: "America/New_York") }
  let(:merchant) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }
  let(:other_merchant) { Merchant.create!(tenant: tenant, name: "Campus Bookstore") }
  let(:student) { User.create!(email: "maya@nyu.edu", password: "password123", tenant: tenant) }

  def sale(amount, merchant: self.merchant, status: "completed", at: Time.current)
    Transaction.create!(user: student, merchant: merchant, kind: "redemption",
                        amount: amount, status: status, created_at: at)
  end

  describe "by default" do
    it "covers today in the campus time zone" do
      report = MerchantIncomeReport.new(merchant: merchant)
      today = ActiveSupport::TimeZone["America/New_York"].today

      expect(report.start_date).to eq(today)
      expect(report.end_date).to eq(today)
    end

    it "totals the completed sales made today" do
      sale(30)
      sale(20)

      report = MerchantIncomeReport.new(merchant: merchant)

      expect(report.total_income).to eq(50)
      expect(report.sales_count).to eq(2)
    end

    it "ignores sales that are pending or failed" do
      sale(30)
      sale(99, status: "pending")
      sale(45, status: "failed")

      expect(MerchantIncomeReport.new(merchant: merchant).total_income).to eq(30)
    end

    it "ignores the sales of other merchants" do
      sale(30)
      sale(70, merchant: other_merchant)

      expect(MerchantIncomeReport.new(merchant: merchant).total_income).to eq(30)
    end

    it "ignores sales from earlier days" do
      sale(30)
      sale(80, at: 2.days.ago)

      expect(MerchantIncomeReport.new(merchant: merchant).total_income).to eq(30)
    end

    it "lists the most recent sales first" do
      older = sale(10, at: 2.hours.ago)
      newer = sale(20, at: 1.hour.ago)

      expect(MerchantIncomeReport.new(merchant: merchant).recent_sales).to eq([ newer, older ])
    end
  end
end
