# Finishes "Sign in with Google" (the button posts to /auth/google_oauth2 and
# OmniAuth brings the student back here). Only verified @nyu.edu addresses from
# NYU's Google Workspace get in. A student without an NYU Pay account yet is sent
# on to pick a campus (GoogleSignupsController).
class GoogleSessionsController < ApplicationController
  NYU_WORKSPACE = "nyu.edu".freeze

  # GET /auth/google_oauth2/callback
  def create
    auth = request.env["omniauth.auth"]
    email = auth&.info&.email.to_s.strip.downcase

    unless nyu_google_account?(auth, email)
      AuditLog.record!("auth.login_failed", changes: { "email" => email, "provider" => "google" })
      return redirect_to login_path, alert: "Use your @nyu.edu Google account to sign in."
    end

    user = User.active.find_by(email: email)
    reset_session

    if user
      session[:user_id] = user.id
      AuditLog.record!("auth.login", user: user, changes: { "provider" => "google" })
      user.claim_welcome_credits!
      notice = user.campus_approval_pending? ? "Your campus request is pending approval." : "Signed in with Google."
      redirect_to dashboard_path, notice: notice
    else
      session[:google_signup] = { "email" => email, "name" => auth.info.name.to_s.strip }
      redirect_to new_google_signup_path, notice: "Pick your campus to finish creating your NYU Pay account."
    end
  end

  # GET /auth/failure (the student cancelled on Google, or the exchange failed)
  def failure
    redirect_to login_path, alert: "Google sign-in was cancelled or failed. Please try again."
  end

  private

  # Google's hd claim is only set for Workspace accounts, so it tells a real
  # NYU account apart from a personal account that happens to use the address.
  def nyu_google_account?(auth, email)
    claims = auth&.extra&.raw_info || {}

    email.match?(User::NYU_EMAIL_FORMAT) &&
      claims["email_verified"].to_s == "true" &&
      claims["hd"] == NYU_WORKSPACE
  end
end
