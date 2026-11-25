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

        unless Receipt.resend_allowed_for?(payment)
          return render_api_error("You have re-sent this receipt too many times today.",
                                  status: :too_many_requests, code: "resend_limit_reached")
        end

        receipt = ReceiptIssuer.new(payment, resend: true).call
        unless receipt
          return render_api_error("Confirm your email address before asking for receipts.",
                                  status: :unprocessable_entity, code: "email_unconfirmed")
        end

        render json: { receipt: receipt_payload(payment.reload) }, status: :accepted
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
          sent_at: latest&.sent_at&.iso8601
        }
      end
    end
  end
end
