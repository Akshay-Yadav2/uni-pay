
class SessionsController < ApplicationController
  def new
  end

  def create
    if password_missing?
      flash.now[:alert] = "Password can't be blank"
      render :new, status: :unprocessable_content
      return
    end

    user = User.find_by(email: params[:email].to_s.strip.downcase)

    if user&.authenticate(params[:password])
      reset_session
      session[:user_id] = user.id
      redirect_to "/dashboard", notice: "Signed in successfully."
    else
      flash.now[:alert] = "Invalid email or password"
      render :new, status: :unprocessable_content
    end
  end

  def destroy
    reset_session
    redirect_to login_path, notice: "Signed out successfully."
  end

  private

  def password_missing?
    params[:password].blank?
  end
end
