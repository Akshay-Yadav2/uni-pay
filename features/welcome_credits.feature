@welcome_credits
Feature: Welcome credits on first login
  As a new NYU student
  I want some credits the first time I sign in
  So that I can try NYU Pay straight away

  Background:
    Given the following NYU Pay users exist:
      | name      | email          | balance |
      | Ana Lopez | al1234@nyu.edu | 0       |

  # Happy path
  Scenario: A student gets 100 credits the first time they log in
    When I am logged in to NYU Pay as "al1234@nyu.edu"
    Then the NYU Pay balance of "al1234@nyu.edu" should be 100 credits
    When I visit my wallet page
    Then I should see "Welcome bonus"

  # Sad path
  Scenario: Logging in again does not pay the bonus twice
    Given I am logged in to NYU Pay as "al1234@nyu.edu"
    And I click the logout option
    When I am logged in to NYU Pay as "al1234@nyu.edu"
    Then the NYU Pay balance of "al1234@nyu.edu" should be 100 credits
