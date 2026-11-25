module Api
  module V1
    # The API half of feature 16: POST /api/v1/transactions answers 202 for a
    # large transfer, and the client finishes it here with the texted code.
    class TransferVerificationsController < BaseController
      RESEND_REFUSALS = {
        too_soon: [ "resend_too_soon", "Please wait a minute before asking for another code." ],
        too_many: [ "resend_limit_reached", "You have asked for too many codes for this transfer." ]
      }.freeze

      before_action :load_transfer
      before_action :require_pending_verification

      # POST /api/v1/transfers/:transfer_id/verification
      def create
        code = params.require(:code)

        case @transfer.sms_verification.verify(code)
        when :ok then complete_transfer
        when :invalid then wrong_code
        when :expired
          render_api_error("That code has expired. Ask for a new one.", status: :gone, code: "code_expired")
        when :locked
          @transfer.cancel!
          render_api_error("This transfer has been cancelled for your security.", status: :forbidden,
                                                                                  code: "verification_locked")
        when :unavailable
          render_api_error("We could not check your code right now. Please try again.",
                           status: :service_unavailable, code: "verification_unavailable")
        end
      end

      # POST /api/v1/transfers/:transfer_id/verification/resend
      def resend
        refusal = SmsVerification.resend_refusal_for(@transfer)
        if refusal
          code, message = RESEND_REFUSALS.fetch(refusal)
          return render_api_error(message, status: :too_many_requests, code: code)
        end

        if Twilio::VerificationSender.new(@transfer).call.ok?
          render json: { sms_sent_to: @transfer.reload.sms_verification.masked_destination }, status: :accepted
        else
          render_api_error("We could not send your verification code. Please try again.",
                           status: :bad_gateway, code: "sms_failed")
        end
      end

      private

      def load_transfer
        @transfer = current_user.sent_transfers.find(params[:transfer_id])
      end

      def require_pending_verification
        return if @transfer.status == "pending_verification" && @transfer.sms_verification

        render_api_error("This transfer is not waiting for an SMS code.", status: :conflict,
                                                                          code: "not_pending_verification")
      end

      def complete_transfer
        unless @transfer.complete!
          return render_api_error("You do not have enough credits to send that transfer.",
                                  status: :unprocessable_entity, code: "insufficient_credits")
        end

        render json: { transaction: transfer_payload, wallet: wallet_payload(current_user) }
      end

      def wrong_code
        remaining = OneTimeCode::MAX_ATTEMPTS - @transfer.sms_verification.attempts
        render_api_error("That code is not correct.", status: :unprocessable_entity, code: "invalid_code",
                                                      details: [ "#{remaining} #{'attempt'.pluralize(remaining)} remaining" ])
      end

      # Same shape as POST /api/v1/transactions, so clients handle one object.
      def transfer_payload
        {
          id: @transfer.id,
          reference: @transfer.reference,
          amount: @transfer.amount,
          fee: @transfer.fee,
          recipient: @transfer.recipient.display_name,
          status: @transfer.status
        }
      end
    end
  end
end
