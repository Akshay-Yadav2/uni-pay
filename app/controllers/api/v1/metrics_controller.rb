module Api
  module V1
    class MetricsController < BaseController
      include MerchantStaffOnly

      # GET /api/v1/metrics?start_date=&end_date=
      def index
        report = MerchantIncomeReport.new(
          merchant: current_merchant, start_date: params[:start_date], end_date: params[:end_date]
        )

        unless report.valid?
          return render_api_error(report.error_message, status: :unprocessable_content, code: "invalid_date_range")
        end

        render json: { metrics: report_payload(report) }
      end

      private

      def report_payload(report)
        {
          start_date: report.start_date.iso8601,
          end_date: report.end_date.iso8601,
          time_zone: report.time_zone.name,
          total_income: report.total_income,
          sales_count: report.sales_count,
          daily_totals: report.daily_totals.map { |day, income| { date: day.iso8601, income: income } },
          recent_sales: report.recent_sales.map { |sale| sale_payload(sale) }
        }
      end

      def sale_payload(sale)
        {
          id: sale.id,
          reference: sale.reference,
          amount: sale.amount,
          student: sale.user.display_name,
          created_at: sale.created_at.iso8601
        }
      end
    end
  end
end
