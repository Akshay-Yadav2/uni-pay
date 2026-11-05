# frozen_string_literal: true

# Lets step definitions move the clock (travel / travel_to) for time-based
# rules such as PayDrop requests expiring after 2 minutes, and always puts
# the clock back after each scenario so other features are not affected.
World(ActiveSupport::Testing::TimeHelpers)

After do
  travel_back
end
