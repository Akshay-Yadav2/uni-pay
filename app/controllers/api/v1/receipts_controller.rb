module Api
  module V1
    # The API half of feature 17: a student's payments with the status of their
    # emailed receipt, and resending one, with the same rules as the web page.
    class ReceiptsController < BaseController
      # GET /api/v1/receipts
      def index
        payments = current_user.transactions.includes(:merchant, :receipts).order(created_at: :desc)

        render json: { receipts: payments.map { |payment| receipt_payload(payment) } }
      end

      # POST /api/v1/receipts
      def create
        payment = current_user.transactions.find(params.require(:transaction_id))
        result = ReceiptResend.new(payment).call

        case result.outcome
        when :queued
          render json: { receipt: receipt_payload(payment.reload) }, status: :accepted
        when :limit_reached
          render_api_error(ReceiptResend::MESSAGES[:limit_reached], status: :too_many_requests,
                                                                   code: "resend_limit_reached")
        when :email_unconfirmed
          render_api_error(ReceiptResend::MESSAGES[:email_unconfirmed], status: :unprocessable_entity,
                                                                       code: "email_unconfirmed")
        end
      end

      private

      def receipt_payload(payment)
        latest = payment.latest_receipt
        {
          transaction_id: payment.id,
          reference: payment.reference,
          merchant: payment.merchant.name,
          amount: payment.amount,
          kind: payment.kind,
          created_at: payment.created_at.iso8601,
          receipt_status: latest&.status || "none",
          sent_at: latest&.sent_at&.iso8601,
          delivery_status: latest&.delivery_status,
          delivery_status_at: latest&.delivery_status_at&.iso8601
        }
      end
    end
  end
end
