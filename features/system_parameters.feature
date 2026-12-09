Feature: Global transfer parameters
  As a system administrator
  I want to configure daily transfer limits
  So that the platform can enforce current policy

  Scenario: An administrator updates the free-user daily limit
    Given an admin user exists with email "admin@nyu.edu"
    And I am logged in to Uni Pay as "admin@nyu.edu"
    When I follow "System parameters"
    And I fill in "Free daily transfer limit" with "75"
    And I press "Save parameters"
    Then I should see "System parameters were successfully updated"

  Scenario: An administrator lowers a limit after raising it
    Given an admin user exists with email "admin@nyu.edu"
    And I am logged in to Uni Pay as "admin@nyu.edu"
    When I follow "System parameters"
    And I fill in "Free daily transfer limit" with "100"
    And I press "Save parameters"
    And I fill in "Free daily transfer limit" with "30"
    And I press "Save parameters"
    Then I should see "System parameters were successfully updated"
    And the "Free daily transfer limit" field should contain "30"

  Scenario: A student cannot update global parameters
    Given a student user exists with email "student@nyu.edu"
    And I am logged in to Uni Pay as "student@nyu.edu"
    When I visit "/admin/system_parameters/edit"
    Then I should be redirected to the home page
