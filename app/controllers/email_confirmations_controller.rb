class EmailConfirmationsController < ApplicationController
  before_action :require_confirmation_sign_in, only: :create

  # POST /email_confirmation - email the signed-in student a confirmation link
  def create
    if current_user.email_confirmed?
      redirect_to receipts_path, notice: "Your email address is already confirmed."
    elsif EmailConfirmation.too_soon_for?(current_user)
      redirect_to receipts_path, alert: "Please wait a minute before asking for another confirmation email."
    else
      EmailConfirmation.record_request(current_user)
      DeliverEmailConfirmationJob.perform_later(current_user.id)
      redirect_to receipts_path, notice: "Confirmation email sent to #{current_user.email}"
    end
  end

  # GET /email_confirmation?token=... - the link in the email. It works without
  # signing in, since the link may be opened on another device.
  def show
    outcome, = EmailConfirmation.confirm!(params[:token])
    destination = current_user ? receipts_path : login_path

    case outcome
    when :confirmed
      redirect_to destination, notice: "Email confirmed. Receipts will now be emailed to you."
    when :already_confirmed
      redirect_to destination, notice: "Your email address is already confirmed."
    else
      redirect_to destination, alert: "That confirmation link is invalid or has expired."
    end
  end

  private

  def require_confirmation_sign_in
    require_sign_in("Please sign in to confirm your email address.")
  end
end
