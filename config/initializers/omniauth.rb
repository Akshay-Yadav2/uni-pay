# "Sign in with Google". The client id and secret come from a Google Cloud OAuth
# client (APIs & Services > Credentials, type "Web application") whose authorized
# redirect URI is <host>/auth/google_oauth2/callback.
#
# hd: "nyu.edu" asks Google to show only NYU accounts; GoogleSessionsController
# checks the returned account again, because the hint alone can be bypassed.
Rails.application.config.middleware.use OmniAuth::Builder do
  provider :google_oauth2,
           ENV.fetch("GOOGLE_CLIENT_ID", nil),
           ENV.fetch("GOOGLE_CLIENT_SECRET", nil),
           scope: "email,profile",
           hd: "nyu.edu",
           prompt: "select_account"
end

OmniAuth.config.logger = Rails.logger
# Send failures (cancelled consent, bad state) to /auth/failure in every
# environment instead of raising in development.
OmniAuth.config.on_failure = proc { |env| OmniAuth::FailureEndpoint.new(env).redirect_to_failure }
