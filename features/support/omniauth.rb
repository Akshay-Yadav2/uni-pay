# Google sign-in never leaves the test process: OmniAuth's test mode answers
# /auth/google_oauth2 with whatever account a scenario sets up.
OmniAuth.config.test_mode = true

module GoogleAccountHelpers
  def mock_google_account(email:, name: "Google Student")
    hd = email.end_with?("@nyu.edu") ? "nyu.edu" : nil
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2",
      uid: "google-#{email}",
      info: { email: email, name: name },
      extra: { raw_info: { email: email, email_verified: true, hd: hd } }
    )
  end
end

World(GoogleAccountHelpers)

After do
  OmniAuth.config.mock_auth[:google_oauth2] = nil
end
