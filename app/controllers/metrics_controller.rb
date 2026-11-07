class MetricsController < ApplicationController
  include MerchantOnly

  # GET /metrics
  def index
    @report = MerchantIncomeReport.new(
      merchant: current_merchant, start_date: params[:start_date], end_date: params[:end_date]
    )

    return if @report.valid?

    flash.now[:alert] = @report.error_message
    render :index, status: :unprocessable_content
  end
end
