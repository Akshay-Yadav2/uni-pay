module Api
  module V1
    # Admins and moderators work through open disputes here.
    class DisputesController < BaseController
      include DisputePayload

      before_action { require_api_role(current_user.dispute_staff?) }
      before_action :load_dispute, only: [ :reverse, :reject ]

      def index
        disputes = Dispute.awaiting_review.includes(:opened_by, :resolved_by, :transfer)
        render json: { disputes: disputes.map { |dispute| dispute_payload(dispute) } }
      end

      def reverse
        reversal = TransferReversal.new(@dispute, admin: current_user, note: params[:resolution_note],
                                                  ip_address: request.remote_ip)
        reversal.call ? render_dispute : render_api_error(reversal.error, status: :unprocessable_content, code: "reversal_failed")
      end

      def reject
        if @dispute.reject!(admin: current_user, note: params[:resolution_note])
          render_dispute
        else
          message = @dispute.errors.full_messages.to_sentence.presence || "This dispute is already closed"
          render_api_error(message, status: :unprocessable_content, code: "validation_failed")
        end
      end

      private

      def load_dispute
        @dispute = Dispute.find(params[:id])
      end

      def render_dispute
        render json: { dispute: dispute_payload(@dispute.reload) }
      end
    end
  end
end
