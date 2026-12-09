class TransfersController < ApplicationController
  UNVERIFIED_PHONE_MESSAGE = "Verify a phone number before sending large transfers.".freeze
  PROVIDER_FAILURE_MESSAGE = "We could not send your verification code. Please try again.".freeze

  before_action :require_transfer_sign_in
  before_action :require_credit_sender

  def new
    @transfer = Transfer.new
    @wallet = current_wallet
    @query = params[:query]
    @results = User.recipients_for(current_user, @query) if @query
  end

  def create
    @transfer = build_transfer

    return reject(missing_recipient_message) unless @transfer.recipient
    return reject(@transfer.errors[:base].first || "That transfer is not valid.") unless @transfer.valid?
    return reject(Transfer.daily_limit_message(current_user)) if @transfer.exceeds_daily_limit?

    @transfer.requires_sms_verification? ? start_verification : post_immediately
  end

  private

  def require_transfer_sign_in
    require_sign_in("Please sign in to send credits.")
  end

  def build_transfer
    Transfer.new(
      sender: current_user,
      recipient: find_recipient,
      amount: transfer_params[:amount]
    )
  end

  def find_recipient
    if transfer_params[:recipient_id].present?
      User.sendable_by(current_user).find_by(id: transfer_params[:recipient_id])
    else
      User.recipient_typed_by(current_user, transfer_params[:recipient_name])
    end
  end

  def missing_recipient_message
    if transfer_params[:recipient_id].blank? &&
       User.recipients_named(current_user, transfer_params[:recipient_name]).count > 1
      "More than one student is named that. Search and pick the right one from the list."
    else
      "We couldn't find that student. Search by name or NYU email and pick them from the list."
    end
  end

  def transfer_params
    params.fetch(:transfer, {}).permit(:recipient_id, :recipient_name, :amount)
  end

  def start_verification
    return redirect_to(new_phone_verification_path, alert: UNVERIFIED_PHONE_MESSAGE) unless current_user.phone_verified?

    @transfer.save!

    if Twilio::VerificationSender.new(@transfer).call.ok?
      redirect_to verify_transfer_path(@transfer),
                  notice: "Code sent to #{@transfer.sms_verification.masked_destination}"
    else
      reject(PROVIDER_FAILURE_MESSAGE)
    end
  end

  def post_immediately
    @transfer.save!

    if @transfer.complete!
      redirect_to wallet_path,
                  notice: "Transfer completed. Sent #{@transfer.amount} credits to #{@transfer.recipient.display_name}."
    else
      reject("You do not have enough credits to send that transfer.")
    end
  end

  def within_daily_limit?
    current_user.wallet&.remaining_daily_allowance.to_i >= @transfer.amount.to_i
  end


  def reject(message)
    flash.now[:alert] = message
    @wallet = current_wallet
    render :new, status: :unprocessable_entity
  end
end
