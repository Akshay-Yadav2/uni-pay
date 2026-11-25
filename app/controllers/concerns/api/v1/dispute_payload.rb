module Api
  module V1
    # How a dispute looks in API responses.
    module DisputePayload
      private

      def dispute_payload(dispute)
        {
          id: dispute.id,
          transfer_reference: dispute.transfer.reference,
          amount: dispute.transfer.amount,
          reason: dispute.reason,
          status: dispute.status,
          opened_by: dispute.opened_by.email,
          resolution_note: dispute.resolution_note,
          resolved_by: dispute.resolved_by&.email
        }
      end
    end
  end
end
