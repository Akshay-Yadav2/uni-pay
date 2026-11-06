class MetricsController < ApplicationController
  include MerchantOnly

  # GET /metrics
  def index
    @report = MerchantIncomeReport.new(merchant: current_merchant)
  end
end
