
Feature: Manage personal profile
  As a registered NYU student
  I want to view and update my personal profile
  So that my account information stays accurate and secure

  Scenario: Student views their profile
    Given I am logged in for profile management
    When I visit my profile page
    Then I should see my profile name and NYU email

  Scenario: Student sees their role on their profile
    Given I am logged in for profile management
    When I visit my profile page
    Then I should see my role is "Student"

  Scenario: Staff see their own role on their profile
    Given I am logged in for profile management as a "moderator"
    When I visit my profile page
    Then I should see my role is "Moderator"

  Scenario: Student cannot view a profile without logging in
    Given I am not logged in for profile management
    When I visit my profile page
    Then I should be redirected to login for profile access

  Scenario: Student updates their display name
    Given I am logged in for profile management
    When I visit the edit profile page
    And I change my display name to "Alex Student"
    And I save my profile changes
    Then I should see "Alex Student" on my profile

  Scenario: Student cannot save a blank display name
    Given I am logged in for profile management
    When I visit the edit profile page
    And I change my display name to ""
    And I save my profile changes
    Then I should see a display name validation error

  Scenario: Student cannot edit another student's profile
  Given I am logged in for profile management
  And another registered user exists
  When I try to update another user's profile
  Then the other user's profile should remain unchanged
  And only my own profile should be updated

  Scenario: Student changes their password successfully
    Given I am logged in for profile management
    When I visit the change password page
    And I enter "Password123!" as my current profile password
    And I enter "NewPassword456!" as my new profile password
    And I submit the password change
    Then I should see a password updated message

  Scenario: Student enters an incorrect current password
    Given I am logged in for profile management
    When I visit the change password page
    And I enter "WrongPassword" as my current profile password
    And I enter "NewPassword456!" as my new profile password
    And I submit the password change
    Then I should see an incorrect current password error

  Scenario: Student leaves the new password blank
    Given I am logged in for profile management
    When I visit the change password page
    And I enter "Password123!" as my current profile password
    And I enter "" as my new profile password
    And I submit the password change
    Then I should see a new password validation error

  Scenario: Student can use their new password after changing it
    Given I am logged in for profile management
    When I change my profile password from "Password123!" to "NewPassword456!"
    And I log out of my profile session
    And I log in with my new profile password "NewPassword456!"
    Then I should be logged in with my updated password

