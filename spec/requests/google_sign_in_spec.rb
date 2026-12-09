require "rails_helper"

RSpec.describe "Sign in with Google", type: :request do
  let!(:tandon) { Tenant.create!(name: "NYU Tandon") }

  around do |example|
    OmniAuth.config.test_mode = true
    example.run
  ensure
    OmniAuth.config.mock_auth[:google_oauth2] = nil
    OmniAuth.config.test_mode = false
  end

  def google_returns(email:, name: "Google Student", hd: "nyu.edu", email_verified: true)
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2",
      uid: "google-#{email}",
      info: { email: email, name: name },
      extra: { raw_info: { email: email, email_verified: email_verified, hd: hd } }
    )
  end

  def sign_in_with_google
    post "/auth/google_oauth2"
    follow_redirect!
  end

  describe "an existing Uni Pay account" do
    let!(:student) { User.create!(name: "Ana Lopez", email: "al1234@nyu.edu", password: "password123", tenant: tandon) }

    it "signs the student in and audit-logs it" do
      google_returns(email: "AL1234@nyu.edu")

      sign_in_with_google

      expect(response).to redirect_to("/dashboard")
      expect(flash[:notice]).to eq("Signed in with Google.")
      follow_redirect!
      expect(response.body).to include("Ana Lopez")
      expect(AuditLog.find_by!(event: "auth.login", user: student).audited_changes).to eq("provider" => "google")
    end
  end

  describe "accounts that are not NYU" do
    it "refuses a personal Google account" do
      google_returns(email: "someone@gmail.com", hd: nil)

      sign_in_with_google

      expect(response).to redirect_to(login_path)
      expect(flash[:alert]).to eq("Use your @nyu.edu Google account to sign in.")
      expect(session[:user_id]).to be_nil
      expect(AuditLog.find_by!(event: "auth.login_failed").audited_changes)
        .to eq("email" => "someone@gmail.com", "provider" => "google")
    end

    it "refuses an nyu.edu address Google has not verified" do
      User.create!(email: "al1234@nyu.edu", password: "password123", tenant: tandon)
      google_returns(email: "al1234@nyu.edu", email_verified: false)

      sign_in_with_google

      expect(response).to redirect_to(login_path)
      expect(session[:user_id]).to be_nil
    end

    it "refuses an nyu.edu address from outside NYU's Google Workspace" do
      google_returns(email: "al1234@nyu.edu", hd: "gmail.com")

      sign_in_with_google

      expect(response).to redirect_to(login_path)
      expect(session[:user_id]).to be_nil
    end
  end

  describe "a new student" do
    it "picks a campus and gets an account with a confirmed email" do
      google_returns(email: "new123@nyu.edu", name: "Nia New")

      sign_in_with_google
      expect(response).to redirect_to(new_google_signup_path)

      get new_google_signup_path
      expect(response.body).to include("new123@nyu.edu", "Nia New", "NYU Tandon")

      expect do
        post google_signup_path, params: { tenant_id: tandon.id }
      end.to change(User, :count).by(1)

      user = User.find_by!(email: "new123@nyu.edu")
      expect(user).to have_attributes(name: "Nia New", requested_tenant: tandon, tenant: nil)
      expect(user.email_confirmed_at).to be_present
      expect(session[:user_id]).to eq(user.id)
      expect(response).to redirect_to(dashboard_path)
    end

    it "thanks the student by email for creating an account" do
      google_returns(email: "new123@nyu.edu", name: "Nia New")
      sign_in_with_google

      expect do
        post google_signup_path, params: { tenant_id: tandon.id }
      end.to have_enqueued_job(DeliverWelcomeEmailJob)
    end

    it "asks again when no campus is picked" do
      google_returns(email: "new123@nyu.edu")
      sign_in_with_google

      post google_signup_path, params: { tenant_id: "" }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Campus must be selected")
      expect(User.where(email: "new123@nyu.edu")).not_to exist
    end

    it "cannot finish a Google sign-up without going through Google" do
      get new_google_signup_path
      expect(response).to redirect_to(signup_path)

      post google_signup_path, params: { tenant_id: tandon.id }
      expect(response).to redirect_to(signup_path)
      expect(User.count).to eq(0)
    end
  end

  it "sends a cancelled Google sign-in back to the login page" do
    OmniAuth.config.mock_auth[:google_oauth2] = :access_denied

    sign_in_with_google
    follow_redirect!

    expect(response).to redirect_to(login_path)
    expect(flash[:alert]).to eq("Google sign-in was cancelled or failed. Please try again.")
  end

  it "offers Google on the login and sign-up pages" do
    get login_path
    expect(response.body).to include("Sign in with Google", "Sign up")

    get signup_path
    expect(response.body).to include("Sign up with Google", "Log in")
  end
end
