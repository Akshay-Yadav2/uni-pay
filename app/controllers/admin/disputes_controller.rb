module Admin
  class DisputesController < ApplicationController
    include AdminOnly

    HISTORY_LIMIT = 100

    before_action :load_dispute, only: [ :show, :reverse, :reject ]

    # GET /admin/disputes
    def index
      @disputes = Dispute.awaiting_review.includes(transfer: [ :sender, :recipient ])
      @decided_disputes = Dispute.decided.includes(:resolved_by, transfer: [ :sender, :recipient ]).limit(HISTORY_LIMIT)
    end

    # GET /admin/disputes/:id
    def show
    end

    # POST /admin/disputes/:id/reverse
    def reverse
      reversal = TransferReversal.new(@dispute, admin: current_user, note: params[:resolution_note],
                                                ip_address: request.remote_ip)

      if reversal.call
        redirect_to admin_disputes_path, notice: "Transfer #{@dispute.transfer.reference} reversed"
      else
        show_again(reversal.error)
      end
    end

    # POST /admin/disputes/:id/reject
    def reject
      if @dispute.reject!(admin: current_user, note: params[:resolution_note])
        redirect_to admin_disputes_path, notice: "Dispute for transfer #{@dispute.transfer.reference} rejected"
      else
        show_again(@dispute.errors.full_messages.to_sentence.presence || "This dispute is already closed")
      end
    end

    private

    def allowed_on_admin_page?
      current_user.dispute_staff?
    end

    def load_dispute
      @dispute = Dispute.find(params[:id])
    end

    def show_again(message)
      flash.now[:alert] = message
      render :show, status: :unprocessable_content
    end
  end
end
