# Second half of "Sign up with Google". Google has already vouched for the
# @nyu.edu address, so the student only picks a campus. The email and name come
# from the session GoogleSessionsController wrote, never from this form.
class GoogleSignupsController < ApplicationController
  before_action :load_google_identity

  # GET /signup/google/new
  def new
    @user = User.new(email: @identity["email"], name: @identity["name"])
    @tenants = Tenant.order(:name)
  end

  # POST /signup/google
  def create
    registration = StudentRegistration.new(google_user_attributes)
    @user = registration.user
    @user.email_confirmed_at = Time.current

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

  def load_google_identity
    @identity = session[:google_signup]
    return if @identity.is_a?(Hash) && @identity["email"].present?

    redirect_to signup_path, alert: "Choose Sign up with Google to create an account with Google."
  end

  # Accounts made here sign in through Google, so the password is a random one
  # the student never sees (has_secure_password still needs one).
  def google_user_attributes
    password = SecureRandom.base58(32)
    {
      name: @identity["name"].presence,
      email: @identity["email"],
      password: password,
      password_confirmation: password,
      tenant_id: params[:tenant_id]
    }
  end
end
