
class ProfilesController < ApplicationController
  before_action :require_profile_sign_in

  def show
    @user = current_user
  end

  def update
    @user = current_user

    if invalid_display_name?
      @user.errors.add(:name, "can't be blank")
      render :show, status: :unprocessable_content
      return
    end

    if @user.update(profile_params)
      redirect_to profile_path, notice: "Profile updated successfully."
    else
      render :show, status: :unprocessable_content
    end
  end

  private

  def require_profile_sign_in
    require_sign_in("Please sign in to view your profile.")
  end

  def invalid_display_name?
    profile_params[:name].blank?
  end

  def profile_params
    params.require(:user).permit(:name)
  end
end
