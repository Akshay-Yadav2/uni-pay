
@wip
Feature: Log in and log out
  As a registered NYU student
  I want to log in and log out
  So that I can access my account securely

  Scenario: Student logs in with correct credentials
    Given a registered student exists
    And I am on the login page
    When I enter "student@nyu.edu" as my login email
    And I enter "Password123!" as my login password
    And I submit the login form
    Then I should be redirected to the dashboard after login

  Scenario: Student enters an incorrect password
    Given a registered student exists
    And I am on the login page
    When I enter "student@nyu.edu" as my login email
    And I enter "WrongPassword" as my login password
    And I submit the login form
    Then I should see an invalid credentials error

  Scenario: Student tries to log in with an unknown email
    Given I am on the login page
    When I enter "unknown@nyu.edu" as my login email
    And I enter "Password123!" as my login password
    And I submit the login form
    Then I should see an invalid credentials error

  Scenario: Student tries to log in with a blank password
    Given I am on the login page
    When I enter "student@nyu.edu" as my login email
    And I enter "" as my login password
    And I submit the login form
    Then I should see a missing login field error

  Scenario: Student logs out successfully
    Given I am logged in as a registered student
    When I click the logout option
    Then I should be redirected to the login page

  Scenario: Student cannot access the dashboard after logout
    Given I am logged in as a registered student
    When I click the logout option
    And I visit the protected dashboard
    Then I should be redirected to the login page

  Scenario: Student stays logged in while navigating
    Given I am logged in as a registered student
    When I visit the protected dashboard
    Then I should still be logged in
