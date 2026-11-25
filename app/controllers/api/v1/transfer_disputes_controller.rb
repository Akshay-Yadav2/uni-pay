module Api
  module V1
    # A student disputes a transfer they sent or received.
    class TransferDisputesController < BaseController
      include DisputePayload

      def create
        transfer = Transfer.where(sender: current_user).or(Transfer.where(recipient: current_user))
                           .find(params[:transfer_id])
        dispute = transfer.disputes.create!(opened_by: current_user, reason: params[:reason])

        render json: { dispute: dispute_payload(dispute) }, status: :created
      end
    end
  end
end
