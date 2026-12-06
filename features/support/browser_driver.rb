# Scenarios tagged @javascript run in headless Chrome, so the page's own JavaScript runs
# (PayDrop sharing the phone's location, for example). Chrome's DevTools protocol lets a
# scenario say where each "phone" is (see paydrop_location_steps.rb).
Capybara.register_driver :headless_chrome do |app|
  options = Selenium::WebDriver::Chrome::Options.new
  %w[--headless=new --window-size=1280,900 --no-sandbox --disable-dev-shm-usage].each { |arg| options.add_argument(arg) }
  Capybara::Selenium::Driver.new(app, browser: :chrome, options: options)
end

Capybara.javascript_driver = :headless_chrome
Capybara.server = :puma, { Silent: true }

# Capybara 3.40 resets Chrome between scenarios with Storage.clearDataForOrigin for
# origin "*", which newer Chrome rejects ("* is not a valid URL"). Clear every cookie
# with Network.clearBrowserCookies instead, which is what that call was for.
module ChromeResetWithoutWildcardOrigin
  def execute_cdp(command, params = {})
    return super("Network.clearBrowserCookies", {}) if command == "Storage.clearDataForOrigin" && params[:origin] == "*"

    super
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeResetWithoutWildcardOrigin)
