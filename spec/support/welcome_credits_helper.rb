# Shared by the welcome credit specs and the @welcome_credits Cucumber scenarios: the test
# environment turns the bonus off (config/environments/test.rb), so these turn it back on.
module WelcomeCreditsHelper
  def with_welcome_credits(credits = 100)
    previous = Rails.configuration.x.welcome_credits
    Rails.configuration.x.welcome_credits = credits
    yield
  ensure
    Rails.configuration.x.welcome_credits = previous
  end
end
