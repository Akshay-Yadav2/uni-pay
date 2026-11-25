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

    # Frozen at midday on the campus clock: "2 hours ago" would otherwise fall on
    # yesterday between midnight and 2am, and the report only shows today.
    it "lists the most recent sales first" do
      noon = ActiveSupport::TimeZone["America/New_York"].local(2026, 11, 25, 12)

      travel_to(noon) do
        older = sale(10, at: 2.hours.ago)
        newer = sale(20, at: 1.hour.ago)

        expect(MerchantIncomeReport.new(merchant: merchant).recent_sales).to eq([ newer, older ])
      end
    end
  end

  describe "with a date range" do
    let(:today) { ActiveSupport::TimeZone["America/New_York"].today }

    def report(start_date, end_date)
      MerchantIncomeReport.new(merchant: merchant, start_date: start_date, end_date: end_date)
    end

    before do
      sale(20, at: 3.days.ago)
      sale(40, at: 1.day.ago)
      sale(30)
    end

    it "totals only the sales inside the range, counting both end days" do
      expect(report(today - 1, today).total_income).to eq(70)
    end

    it "can look at a single day in the past" do
      expect(report(today - 3, today - 3).total_income).to eq(20)
    end

    it "accepts ISO date strings, as submitted by the filter form" do
      expect(report((today - 1).iso8601, today.iso8601).total_income).to eq(70)
    end

    it "runs from the start date to today when no end date is given" do
      expect(report(today - 1, nil).total_income).to eq(70)
    end

    it "looks at just the end date when no start date is given" do
      expect(report(nil, today - 1).total_income).to eq(40)
    end

    it "breaks the income down by day, oldest first" do
      expect(report(today - 3, today).daily_totals).to eq(
        (today - 3) => 20, (today - 1) => 40, today => 30
      )
      expect(report(today - 3, today).daily_totals.keys).to eq([ today - 3, today - 1, today ])
    end
  end

  describe "validity and emptiness" do
    let(:today) { ActiveSupport::TimeZone["America/New_York"].today }

    def report(start_date, end_date)
      MerchantIncomeReport.new(merchant: merchant, start_date: start_date, end_date: end_date)
    end

    it "is empty, with a zero total, when there were no sales" do
      report = report(nil, nil)

      expect(report).to be_empty
      expect(report.total_income).to eq(0)
    end

    it "is not empty once a sale exists in the range" do
      sale(30)

      expect(report(nil, nil)).not_to be_empty
    end

    it "is valid when the end date is the same as or after the start date" do
      expect(report(today, today)).to be_valid
      expect(report(today - 2, today)).to be_valid
    end

    it "is invalid when the end date is earlier than the start date" do
      invalid = report(today, today - 3)

      expect(invalid).not_to be_valid
      expect(invalid.error_message).to eq("Invalid date range.")
    end

    it "is invalid when a date cannot be read" do
      expect(report("not-a-date", nil)).not_to be_valid
      expect(report(nil, "2026-13-45")).not_to be_valid
    end

    it "reports no income and no error for a valid range" do
      expect(report(nil, nil).error_message).to be_nil
    end

    it "reports nothing at all for an invalid range, even when sales exist" do
      sale(30)
      invalid = report(today, today - 3)

      expect(invalid.total_income).to eq(0)
      expect(invalid.recent_sales).to be_empty
    end
  end
end
