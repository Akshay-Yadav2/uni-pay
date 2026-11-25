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

  # Resend. Not finished - needs the 60 second rate limit from story 3.
  def create
    raise NotImplementedError
  end

  private

  def require_verification_sign_in
    require_sign_in("Please sign in to verify this transfer.")
  end

  def load_transfer
    @transfer = current_user.sent_transfers.find(params[:id])
  end
end
