

Feature: Sign up with NYU email
  As a new NYU student
  I want to create an account using my NYU email
  So that I can access the platform

  Background:
    Given I am on the signup page

  Scenario: Student signs up using a valid NYU email
    When I enter "student@nyu.edu" in the email field
    And I enter "Password123!" in the password field
    And I submit the signup form
    Then I should be redirected to the dashboard with campus approval pending

  Scenario: Student tries to register without an email
    When I leave the email field empty
    And I enter "Password123!" in the password field
    And I submit the signup form
    Then I should see an email required error

  Scenario: Student signs up using a non-NYU email
    When I enter "student@gmail.com" in the email field
    And I enter "Password123!" in the password field
    And I submit the signup form
    Then I should see an invalid NYU email error
    And no account should be created

  Scenario: Student tries to register with an existing email
    Given a student account exists with email "student@nyu.edu"
    When I enter "student@nyu.edu" in the email field
    And I enter "Password123!" in the password field
    And I submit the signup form
    Then I should see a duplicate email error

  Scenario: Student signs up with an uppercase NYU email
    When I enter "STUDENT@NYU.EDU" in the email field
    And I enter "Password123!" in the password field
    And I submit the signup form
    Then the registered email should be "student@nyu.edu"

  Scenario: Student tries to register with a misleading email domain
    When I enter "student@nyu.edu.fake.com" in the email field
    And I enter "Password123!" in the password field
    And I submit the signup form
    Then I should see an invalid NYU email error
    And no account should be created

  Scenario: Student tries to register without a password
    When I enter "student@nyu.edu" in the email field
    And I enter "" in the password field
    And I submit the signup form
    Then I should see a password required error
