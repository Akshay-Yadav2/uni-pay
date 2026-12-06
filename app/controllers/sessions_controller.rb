
class SessionsController < ApplicationController
  rate_limit to: 10, within: 1.minute, only: :create, scope: "password_login",
             with: -> { render plain: "Too many login attempts. Try again in a minute.", status: :too_many_requests }

  def new
  end

  def create
    if password_missing?
      flash.now[:alert] = "Password can't be blank"
      render :new, status: :unprocessable_content
      return
    end

    user = User.active.find_by(email: params[:email].to_s.strip.downcase)

    if user&.authenticate(params[:password])
      reset_session
      session[:user_id] = user.id
      AuditLog.record!("auth.login", user: user)
      user.claim_welcome_credits!
      notice = user.campus_approval_pending? ? "Your campus request is pending approval." : "Signed in successfully."
      redirect_to "/dashboard", notice: notice
    else
      log_failed_login(user)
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

  # Ties the attempt to the account when the email exists, otherwise keeps the typed email.
  def log_failed_login(user)
    changes = user ? {} : { "email" => params[:email].to_s.strip.downcase }
    AuditLog.record!("auth.login_failed", user: user, changes: changes)
  end
end
