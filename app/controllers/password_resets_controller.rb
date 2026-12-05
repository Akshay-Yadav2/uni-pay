class PasswordResetsController < ApplicationController
  def new; end

  def create
    user = User.find_by(email: params[:email].to_s.strip.downcase)
    if user && !PasswordReset.too_soon_for?(user)
      PasswordReset.record_request(user)
      DeliverPasswordResetJob.perform_later(user.id)
    end
    redirect_to login_path, notice: "If that email is registered, we sent a password reset link."
  end

  def edit
    @token = params[:token]
    return if PasswordReset.user_for(@token)

    invalid_link
  end

  def update
    @token = params[:token]
    user = PasswordReset.user_for(@token)
    return invalid_link unless user

    if params[:password].blank? || params[:password_confirmation].blank?
      user.errors.add(:base, "Enter and confirm your new password")
    elsif user.update(password: params[:password], password_confirmation: params[:password_confirmation],
                      api_token_version: user.api_token_version + 1)
      reset_session
      redirect_to login_path, notice: "Password changed. Please log in with your new password."
      return
    end

    @user = user
    render :edit, status: :unprocessable_content
  end

  private

  def invalid_link
    redirect_to new_password_reset_path, alert: "That password reset link is invalid or has expired."
  end
end
