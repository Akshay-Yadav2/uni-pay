module Api
  module V1
    class TransactionsController < BaseController
      # GET /api/v1/transactions
      def index
        history = TransactionHistory.new(current_wallet, filter: params[:type], page: params[:page])

        render json: {
          transactions: history.entries.map { |entry| ledger_entry_payload(entry) },
          page: history.page,
          next_page: history.next_page,
          previous_page: history.previous_page
        }
      end

      # POST /api/v1/transactions
      def create
        recipient = find_recipient
        return render_api_error("Recipient was not found", status: :not_found, code: "recipient_not_found") unless recipient

        transfer = Transfer.new(sender: current_user, recipient: recipient,
                                amount: transaction_params[:amount], channel: "standard")

        unless transfer.valid?
          return render_api_error(transfer.errors.full_messages.first, status: :unprocessable_entity,
                                  code: "validation_failed", details: transfer.errors.full_messages)
        end
        if transfer.exceeds_daily_limit?
          return render_api_error(Transfer.daily_limit_message(current_user), status: :forbidden,
                                  code: "daily_limit_reached")
        end
        unless transfer.sender_can_cover?
          return render_api_error("You do not have enough credits to send that transfer.",
                                  status: :unprocessable_entity, code: "insufficient_credits")
        end

        if transfer.requires_sms_verification?
          start_verification(transfer)
        else
          transfer.save!
          transfer.complete!
          render json: { transaction: transaction_payload(transfer), wallet: wallet_payload(current_user) },
                 status: :created
        end
      end

      private

      def transaction_params
        params.permit(:recipient_id, :recipient_name, :amount)
      end

      def find_recipient
        recipients = User.sendable_by(current_user)
        if transaction_params[:recipient_id].present?
          recipients.find_by(id: transaction_params[:recipient_id])
        elsif transaction_params[:recipient_name].present?
          User.recipient_typed_by(current_user, transaction_params[:recipient_name])
        end
      end

      # Big sends wait for the SMS code, just like the web form.
      def start_verification(transfer)
        unless current_user.phone_verified?
          return render_api_error("Verify a phone number before sending large transfers.",
                                  status: :forbidden, code: "phone_verification_required")
        end

        transfer.save!
        if Twilio::VerificationSender.new(transfer).call.ok?
          render json: { transaction: transaction_payload(transfer), wallet: wallet_payload(current_user) },
                 status: :accepted
        else
          render_api_error("We could not send your verification code. Please try again.",
                           status: :bad_gateway, code: "sms_failed")
        end
      end

      def transaction_payload(transfer)
        {
          id: transfer.id,
          reference: transfer.reference,
          amount: transfer.amount,
          fee: transfer.fee,
          recipient: transfer.recipient.display_name,
          status: transfer.status
        }
      end
    end
  end
end
