@javascript
Feature: Install NYU Pay as an app
  As a student
  I want an Install app button in every browser
  So that I can put NYU Pay on my phone or computer even when the browser won't ask me

  # Like Chrome on a site it has flagged, or Firefox: the browser never offers its own
  # install dialog, so the button explains where to find Install in the browser's menu.
  Scenario: The Install app button explains how to install when the browser won't ask
    When I open the NYU Pay login page in a browser that won't offer to install apps
    Then I should see the Install app button
    When I press the Install app button
    Then I should see the install steps for Chrome
    When I close the install steps
    Then I should not see the install steps
