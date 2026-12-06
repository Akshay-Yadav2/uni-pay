# The test environment turns the welcome bonus off so other scenarios keep their exact
# balances (config/environments/test.rb). Scenarios tagged @welcome_credits turn it on.
require Rails.root.join("spec/support/welcome_credits_helper")

World(WelcomeCreditsHelper)

Around("@welcome_credits") do |_scenario, block|
  with_welcome_credits { block.call }
end
