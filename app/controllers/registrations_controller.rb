
class RegistrationsController < ApplicationController
  rate_limit to: 10, within: 1.minute, only: :create, scope: "signup",
             with: -> { render plain: "Too many signup attempts. Try again in a minute.", status: :too_many_requests }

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
      @user.claim_welcome_credits!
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
