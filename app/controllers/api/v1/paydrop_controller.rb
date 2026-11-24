module Api
  module V1
    class PaydropController < BaseController
      def show
        render json: snapshot
      end

      def update_location
        presence = current_user.paydrop_presence || current_user.build_paydrop_presence
        presence.assign_attributes(
          latitude: params[:latitude],
          longitude: params[:longitude],
          last_seen_at: Time.current
        )

        if presence.save
          head :no_content
        else
          render_api_error(
            "Location is invalid",
            status: :unprocessable_entity,
            code: "validation_failed",
            details: presence.errors.full_messages
          )
        end
      end

      private

      def snapshot
        wallet = current_user.wallet || current_user.create_wallet!(balance: 0)
        {
          user: user_payload(current_user),
          wallet: wallet_payload(current_user),
          transactions: wallet.recent_entries.map { |entry| ledger_entry_payload(entry) },
          recipients: User.sendable_by(current_user).order(:name).limit(100).map do |user|
            {
              id: user.id,
              name: user.display_name,
              payment_id: "NXXXXXX#{user.id}",
              verified: user.email_confirmed?
            }
          end
        }
      end
    end
  end
end
