module Api
  module V1
    class TransfersController < BaseController
      def create
        unless current_user.can_send_credits?
          return render_api_error("#{current_user.role_name} accounts don't hold credits.", status: :forbidden, code: "no_credits")
        end

        recipient = if transfer_params[:recipient_id].present?
          User.sendable_by(current_user).find_by(id: transfer_params[:recipient_id])
        else
          User.recipient_typed_by(current_user, transfer_params[:recipient_name])
        end
        transfer = Transfer.new(
          sender: current_user,
          recipient: recipient,
          amount: transfer_params[:amount],
          channel: "standard"
        )

        if recipient.nil?
          return render_api_error(
            "Recipient was not found",
            status: :unprocessable_entity,
            code: "recipient_not_found"
          )
        end

        if transfer.valid? && !transfer.exceeds_daily_limit? && transfer.save && transfer.complete!
          render json: {
            transfer: {
              id: transfer.id,
              reference: transfer.reference,
              amount: transfer.amount,
              recipient: recipient.display_name,
              status: transfer.status
            },
            wallet: wallet_payload(current_user)
          }, status: :created
        else
          errors = transfer.errors.full_messages
          errors << Transfer.daily_limit_message(current_user) if errors.empty? && transfer.exceeds_daily_limit?
          errors << "You do not have enough credits to send that transfer." if errors.empty?
          render_api_error(
            errors.first || "Transfer could not be completed",
            status: :unprocessable_entity,
            code: "validation_failed",
            details: errors
          )
        end
      end

      private

      def transfer_params
        params.permit(:recipient_id, :recipient_name, :amount)
      end
    end
  end
end
