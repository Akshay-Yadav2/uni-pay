# Step definitions for features/install_app.feature

INSTALL_BUTTON = ".auth-install [data-pwa-install]".freeze
INSTALL_HELP = ".auth-install [data-pwa-install-help]".freeze

When("I open the Uni Pay login page in a browser that won't offer to install apps") do
  # Swallow Chrome's beforeinstallprompt before the page's own script can see it.
  @install_prompt_blocker = page.driver.browser.execute_cdp("Page.addScriptToEvaluateOnNewDocument", source: <<~JS)["identifier"]
    window.addEventListener("beforeinstallprompt", (event) => event.stopImmediatePropagation(), true)
  JS
  visit login_path
end

# The blocker would otherwise stay on this browser for the scenarios that run after this one.
After do
  next unless @install_prompt_blocker

  page.driver.browser.execute_cdp("Page.removeScriptToEvaluateOnNewDocument", identifier: @install_prompt_blocker)
end

Then("I should see the Install app button") do
  expect(find(INSTALL_BUTTON, wait: 5)).to have_text("Install app")
end

When("I press the Install app button") do
  find(INSTALL_BUTTON).click
end

Then("I should see the install steps for Chrome") do
  within(INSTALL_HELP) do
    expect(page).to have_text("Install Uni Pay")
    expect(find("[data-pwa-help='chrome']")).to have_text("Install")
  end
end

When("I close the install steps") do
  within(INSTALL_HELP) { click_button "Got it" }
end

Then("I should not see the install steps") do
  expect(page).to have_no_css(INSTALL_HELP, visible: true)
end
