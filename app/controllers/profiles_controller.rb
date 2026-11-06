
class ProfilesController < ApplicationController
  before_action :require_profile_sign_in

  def show
    @user = current_user
  end

  def edit
    @user = current_user
  end

  def password
    @user = current_user
  end

  def update
    @user = current_user

    if invalid_display_name?
      @user.errors.add(:name, "can't be blank")
      render :edit, status: :unprocessable_content
      return
    end

    if @user.update(profile_params)
      redirect_to profile_path, notice: "Profile updated successfully."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def update_password
    @user = current_user

    if invalid_password_change?
      render :password, status: :unprocessable_content
      return
    end

    if @user.update(
      password: params[:password],
      password_confirmation: params[:password_confirmation]
    )
      redirect_to profile_path, notice: "Password updated successfully."
    else
      render :password, status: :unprocessable_content
    end
  end

  private

  def require_profile_sign_in
    require_sign_in("Please sign in to view your profile.")
  end

  def invalid_display_name?
    profile_params[:name].blank?
  end

  def invalid_password_change?
    unless @user.authenticate(params[:current_password])
      @user.errors.add(:base, "Current password is incorrect")
      return true
    end

    if params[:password].blank?
      @user.errors.add(:password, "can't be blank")
      return true
    end

    false
  end

  def profile_params
    params.require(:user).permit(:name)
  end
end
