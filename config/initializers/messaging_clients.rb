# Hand the real (or logging) Twilio clients to the senders. to_prepare re-runs
# after every code reload in development, which would otherwise drop them.
# The test suite injects fakes itself, so it is left alone here.
Rails.application.config.to_prepare do
  MessagingClients.install! unless Rails.env.test?
end
