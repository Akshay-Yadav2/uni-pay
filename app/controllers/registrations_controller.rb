
class RegistrationsController < ApplicationController
  def new
    @user = User.new
    @tenants = Tenant.order(:name)
  end

  def create
    registration = StudentRegistration.new(user_params)
    @user = registration.user

    if registration.save
      reset_session
      session[:user_id] = @user.id
      redirect_to dashboard_path, notice: "Account created. Your campus request is pending approval."
    else
      @tenants = Tenant.order(:name)
      render :new, status: :unprocessable_content
    end
  end

  private

  def user_params
    params.require(:user).permit(:name, :email, :password, :password_confirmation, :tenant_id)
  end
end
