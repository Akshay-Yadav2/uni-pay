# Income figures for one merchant over a range of days, read in the campus time zone.
# Only completed sales count toward income.
class MerchantIncomeReport
  attr_reader :start_date, :end_date, :time_zone

  def initialize(merchant:)
    @merchant = merchant
    @time_zone = ActiveSupport::TimeZone[merchant.tenant.time_zone] || Time.zone
    @start_date = @end_date = @time_zone.today
  end

  def total_income
    completed_sales.sum(:amount)
  end

  def sales_count
    completed_sales.count
  end

  def recent_sales
    completed_sales.includes(:user).order(created_at: :desc)
  end

  private

  def completed_sales
    @merchant.transactions.where(status: "completed", created_at: time_range)
  end

  def time_range
    start_date.in_time_zone(time_zone).beginning_of_day..end_date.in_time_zone(time_zone).end_of_day
  end
end
