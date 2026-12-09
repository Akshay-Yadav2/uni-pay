module Api
  module V1
    # The API version of Pay in store: makes a one-time code the student shows at a campus shop.
    # The shop enters it with POST /api/v1/merchant_checkouts.
    class PayInStoreCodesController < BaseController
      # POST /api/v1/pay_in_store_codes with { amount: 20 }
      def create
        token = RedemptionToken.issue(user: current_user, amount: params[:amount])

        if token.persisted?
          render json: { pay_in_store_code: { code: token.code, amount: token.amount, expires_at: token.expires_at.iso8601 } },
                 status: :created
        else
          render_api_error(token.errors.full_messages.to_sentence, status: :unprocessable_content, code: "validation_failed")
        end
      end
    end
  end
end
