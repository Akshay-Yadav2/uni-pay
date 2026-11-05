class TransfersController < ApplicationController
  UNVERIFIED_PHONE_MESSAGE = "Verify a phone number before sending large transfers.".freeze
  PROVIDER_FAILURE_MESSAGE = "We could not send your verification code. Please try again.".freeze

  before_action :require_transfer_sign_in

  def new
    @transfer = Transfer.new
  end

  def create
    @transfer = build_transfer

    return reject("We could not find that student in your school.") unless @transfer.recipient
    return reject("That transfer is not valid.") unless @transfer.valid?

    @transfer.requires_sms_verification? ? start_verification : post_immediately
  end

  private

  def require_transfer_sign_in
    require_sign_in("Please sign in to send credits.")
  end

  def build_transfer
    Transfer.new(
      sender: current_user,
      recipient: find_recipient(transfer_params[:recipient_name]),
      amount: transfer_params[:amount]
    )
  end

  def transfer_params
    params.fetch(:transfer, {}).permit(:recipient_name, :amount)
  end

  def find_recipient(name)
    return nil if name.blank?

    scope = current_user.tenant ? User.where(tenant: current_user.tenant) : User.all
    scope.find_by(name: name)
  end

  def start_verification
    return redirect_to(profile_path, alert: UNVERIFIED_PHONE_MESSAGE) unless current_user.phone_verified?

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
      redirect_to wallet_path, notice: "Transfer completed"
    else
      reject("You do not have enough credits to send that transfer.")
    end
  end

  def reject(message)
    flash.now[:alert] = message
    render :new, status: :unprocessable_entity
  end
end
