module Api
  module V1
    class MerchantCheckoutsController < BaseController
      include MerchantStaffOnly

      # How each TokenCheckout failure is named for API clients.
      ERROR_CODES = {
        blank: "invalid_token_format", # kept from before blank codes had their own message
        invalid_format: "invalid_token_format",
        not_found: "token_not_found",
        expired: "token_expired",
        cancelled: "token_cancelled",
        already_redeemed: "token_already_redeemed",
        insufficient_credits: "insufficient_credits"
      }.freeze

      # POST /api/v1/merchant_checkouts
      def create
        result = TokenCheckout.new(merchant: current_merchant, code: params[:token_code], cashier: current_user).call

        if result.success?
          render json: { checkout: checkout_payload(result) }, status: :created
        else
          render_api_error(result.message, status: :unprocessable_content, code: ERROR_CODES.fetch(result.code))
        end
      end

      private

      def checkout_payload(result)
        payment = result.payment

        {
          message: result.message,
          reference: payment.reference,
          amount: payment.amount,
          status: payment.status,
          merchant: payment.merchant.name,
          redeemed_at: payment.created_at.iso8601
        }
      end
    end
  end
end
