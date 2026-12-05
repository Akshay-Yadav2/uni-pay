Feature: Sign in with Google
  As an NYU student
  I want to use my NYU Google account to log in or sign up
  So that I do not need a separate NYU Pay password

  Scenario: Student with an account signs in with Google
    Given a registered student exists
    And Google will sign me in as "student@nyu.edu"
    And I am on the login page
    When I press "Sign in with Google"
    Then I should be redirected to the dashboard after login
    And I should see "Signed in with Google."

  Scenario: A personal Google account is refused
    Given Google will sign me in as "someone@gmail.com"
    And I am on the login page
    When I press "Sign in with Google"
    Then I should see "Use your @nyu.edu Google account to sign in."

  Scenario: New student signs up with Google
    Given Google will sign me in as "newbie@nyu.edu" named "New Student"
    And I am on the signup page
    When I press "Sign up with Google"
    Then I should see "newbie@nyu.edu"
    When I select "NYU Tandon" from "Campus"
    And I press "Create account"
    Then I should be redirected to the dashboard with campus approval pending

  Scenario: Login and sign-up pages link to each other
    Given I am on the login page
    When I follow "Sign up"
    Then I should see "Sign up with Google"
    When I follow "Log in"
    Then I should see "Sign in with Google"
