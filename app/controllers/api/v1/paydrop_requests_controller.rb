module Api
  module V1
    # The PayDrop handshake for the app: the sender starts it, the recipient sees the code,
    # and the sender confirms with that code. Same rules as the web flow.
    class PaydropRequestsController < BaseController
      before_action :load_own_request, only: [ :show, :confirm ]

      def create
        return render_api_error(PaydropRequest::VIP_ONLY_MESSAGE, status: :forbidden, code: "vip_required") unless current_user.vip?

        recipient = User.find_by(id: params.require(:recipient_id))
        return render_api_error("Recipient was not found", status: :unprocessable_content, code: "recipient_not_found") unless recipient

        unless PaydropPresence.nearby?(current_user, recipient)
          return render_api_error("#{recipient.display_name} is no longer nearby", status: :unprocessable_content, code: "not_nearby")
        end

        paydrop = current_user.sent_paydrop_requests.create!(recipient: recipient, amount: params.require(:amount))
        render json: { paydrop_request: paydrop_payload(paydrop) }, status: :created
      end

      def incoming
        paydrop = PaydropRequest.incoming_for(current_user)
        render json: { paydrop_request: paydrop && paydrop_payload(paydrop, with_code: true) }
      end

      def show
        render json: { paydrop_request: paydrop_payload(@paydrop) }
      end

      def confirm
        result = @paydrop.confirm!(params[:code])

        case result
        when :completed
          render json: { paydrop_request: paydrop_payload(@paydrop), wallet: wallet_payload(current_user) }
        when :sms_required
          render json: { paydrop_request: paydrop_payload(@paydrop), transfer_id: @paydrop.transfer_id,
                         sms_sent_to: @paydrop.transfer.sms_verification.masked_destination }, status: :accepted
        else
          render_api_error(::PaydropRequestsController::CONFIRM_MESSAGES.fetch(result),
                           status: :unprocessable_content, code: result.to_s)
        end
      end

      private

      def load_own_request
        @paydrop = current_user.sent_paydrop_requests.find(params[:id])
      end

      def paydrop_payload(paydrop, with_code: false)
        payload = {
          id: paydrop.id,
          sender: paydrop.sender.display_name,
          recipient: paydrop.recipient.display_name,
          amount: paydrop.amount,
          status: paydrop.status,
          expires_at: paydrop.expires_at.iso8601
        }
        with_code ? payload.merge(code: paydrop.code) : payload
      end
    end
  end
end
