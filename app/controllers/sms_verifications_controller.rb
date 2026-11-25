class SmsVerificationsController < ApplicationController
  before_action :require_verification_sign_in
  before_action :load_transfer

  rescue_from ActiveRecord::RecordNotFound do
    redirect_to wallet_path, alert: "That transfer could not be found."
  end

  def show
    @verification = @transfer.sms_verification
  end

  def update
    @verification = @transfer.sms_verification

    case @verification.verify(params[:code])
    when :ok
      @transfer.complete!
      redirect_to wallet_path, notice: "Transfer completed"
    when :invalid
      flash.now[:alert] = "That code is not correct."
      render :show, status: :unprocessable_entity
    when :expired
      flash.now[:alert] = "That code has expired."
      render :show, status: :unprocessable_entity
    when :locked
      @transfer.cancel!
      redirect_to wallet_path, alert: "This transfer has been cancelled for your security."
    when :unavailable
      flash.now[:alert] = "We could not check your code right now. Please try again."
      render :show, status: :service_unavailable
    end
  end

  RESEND_REFUSALS = {
    too_soon: "Please wait a minute before asking for another code.",
    too_many: "You have asked for too many codes for this transfer."
  }.freeze

  def create
    refusal = SmsVerification.resend_refusal_for(@transfer)

    if refusal == :not_pending
      redirect_to wallet_path, alert: "This transfer is no longer waiting for a code."
    elsif refusal
      redirect_to verify_transfer_path(@transfer), alert: RESEND_REFUSALS.fetch(refusal)
    else
      resend_code
    end
  end

  private

  def resend_code
    if Twilio::VerificationSender.new(@transfer).call.ok?
      redirect_to verify_transfer_path(@transfer),
                  notice: "A new code was sent to #{@transfer.reload.sms_verification.masked_destination}"
    else
      redirect_to verify_transfer_path(@transfer), alert: TransfersController::PROVIDER_FAILURE_MESSAGE
    end
  end

  def require_verification_sign_in
    require_sign_in("Please sign in to verify this transfer.")
  end

  def load_transfer
    @transfer = current_user.sent_transfers.find(params[:id])
  end
end
