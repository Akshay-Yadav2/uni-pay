class PhoneVerificationsController < ApplicationController
  INVALID_NUMBER_MESSAGE = "Enter a 10-digit US phone number.".freeze
  TOO_SOON_MESSAGE = "Please wait a minute before asking for another code.".freeze
  SEND_FAILED_MESSAGE = "We could not send your verification code. Please try again.".freeze

  before_action :require_phone_sign_in

  def new
  end

  def create
    number = PhoneNumber.normalize(params[:phone_number])
    return reject(INVALID_NUMBER_MESSAGE, :unprocessable_entity) unless number
    return reject(TOO_SOON_MESSAGE, :too_many_requests) if PhoneVerification.too_soon_for?(current_user)

    verification = Twilio::PhoneCodeSender.new(current_user, number).call
    return reject(SEND_FAILED_MESSAGE, :unprocessable_entity) unless verification

    redirect_to edit_phone_verification_path, notice: "Code sent to #{verification.masked_destination}"
  end

  def edit
    @verification = PhoneVerification.pending_for(current_user)
    redirect_to new_phone_verification_path unless @verification
  end

  def update
    @verification = PhoneVerification.pending_for(current_user)
    return redirect_to(new_phone_verification_path) unless @verification

    case @verification.confirm!(params[:code])
    when :ok
      redirect_to profile_path, notice: "Phone number verified."
    when :invalid
      ask_again("That code is not correct.", :unprocessable_entity)
    when :expired
      ask_again("That code has expired. Ask for a new one.", :unprocessable_entity)
    when :locked
      redirect_to new_phone_verification_path, alert: "Too many wrong codes. Ask for a new one."
    when :unavailable
      ask_again("We could not check your code right now. Please try again.", :service_unavailable)
    end
  end

  private

  def require_phone_sign_in
    require_sign_in("Please sign in to verify your phone number.")
  end

  def reject(message, status)
    flash.now[:alert] = message
    render :new, status: status
  end

  def ask_again(message, status)
    flash.now[:alert] = message
    render :edit, status: status
  end
end
