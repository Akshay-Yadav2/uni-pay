@welcome_credits
Feature: Welcome credits on first login
  As a new NYU student
  I want some credits the first time I sign in
  So that I can try NYU Pay straight away

  Background:
    Given the following NYU Pay users exist:
      | name      | email          | balance |
      | Ana Lopez | al1234@nyu.edu | 0       |
    And the NYU Pay users all belong to the campus "NYU Tandon"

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

  Scenario: A student waiting for campus approval gets the credits once an admin approves
    Given the following NYU Pay users exist:
      | name        | email          | balance |
      | Pat Pending | pp1234@nyu.edu | 0       |
    And "pp1234@nyu.edu" is waiting for approval to join "NYU Tandon"
    And an admin named "Ada Admin" with email "ada@nyu.edu" belongs to "NYU Tandon"
    When "pp1234@nyu.edu" logs in while their campus request is pending
    Then the NYU Pay balance of "pp1234@nyu.edu" should be 0 credits
    When I click the logout option
    And I am logged in to NYU Pay as "ada@nyu.edu"
    And I approve the campus request from "pp1234@nyu.edu"
    Then the NYU Pay balance of "pp1234@nyu.edu" should be 100 credits
