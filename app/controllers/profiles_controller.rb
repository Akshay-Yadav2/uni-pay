class ProfilesController < ApplicationController
  before_action :require_profile_sign_in

  def show
    @user = current_user
  end

  private

  def require_profile_sign_in
    require_sign_in("Please sign in to view your profile.")
  end
end
