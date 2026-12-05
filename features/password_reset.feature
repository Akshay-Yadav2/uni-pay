Feature: Reset a forgotten password
  As a student who cannot remember my password
  I want a reset link sent to my NYU email
  So that I can sign in again

  Scenario: Student resets a password through the emailed link
    Given a registered student exists
    And I am on the login page
    When I follow the forgot password link
    And I request a password reset for "student@nyu.edu"
    Then a password reset email should be sent to "student@nyu.edu"
    When I follow the password reset link in that email
    And I set a new password to "NewPassword456!"
    Then I should be redirected to the login page
    When I enter "student@nyu.edu" as my login email
    And I enter "NewPassword456!" as my login password
    And I submit the login form
    Then I should be redirected to the dashboard after login
