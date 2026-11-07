# Income figures for one merchant over a range of days, read in the campus time zone.
# Only completed sales count toward income.
class MerchantIncomeReport
  INVALID_RANGE = "Invalid date range.".freeze

  attr_reader :start_date, :end_date, :time_zone

  # Both dates are optional: no end date means today, and no start date means
  # just the end date (a single day).
  def initialize(merchant:, start_date: nil, end_date: nil)
    @merchant = merchant
    @unreadable_date = false
    @time_zone = ActiveSupport::TimeZone[merchant.tenant.time_zone] || Time.zone
    @end_date = parse_date(end_date) || @time_zone.today
    @start_date = parse_date(start_date) || (end_date.present? ? @end_date : @time_zone.today)
  end

  def valid?
    !@unreadable_date && start_date <= end_date
  end

  def error_message
    INVALID_RANGE unless valid?
  end

  def empty?
    !completed_sales.exists?
  end

  def total_income
    completed_sales.sum(:amount)
  end

  def sales_count
    completed_sales.count
  end

  # Income per day (only days that had sales), oldest day first.
  def daily_totals
    completed_sales
      .group_by { |sale| sale.created_at.in_time_zone(time_zone).to_date }
      .transform_values { |sales| sales.sum(&:amount) }
      .sort.to_h
  end

  def recent_sales
    completed_sales.includes(:user).order(created_at: :desc)
  end

  private

  def parse_date(value)
    Date.iso8601(value.to_s) if value.present?
  rescue Date::Error
    @unreadable_date = true
    nil
  end

  def completed_sales
    return @merchant.transactions.none unless valid?

    @merchant.transactions.completed.where(created_at: time_range)
  end

  def time_range
    start_date.in_time_zone(time_zone).beginning_of_day..end_date.in_time_zone(time_zone).end_of_day
  end
end
