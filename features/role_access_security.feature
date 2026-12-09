Feature: Campus-scoped role management
  As a campus administrator
  I want to manage roles for users in my campus
  So that permissions cannot be escalated across campuses

  Scenario: An administrator assigns a permitted role within the campus
    Given a tenant named "NYU Tandon" exists
    And an admin named "Ada Admin" with email "admin@nyu.edu" belongs to "NYU Tandon"
    And a student named "Sam Student" with email "student@nyu.edu" belongs to "NYU Tandon"
    And I am logged in to Uni Pay as "admin@nyu.edu"
    When I follow "Manage users"
    And I follow "Edit Sam Student"
    And I select "merchant" as the role
    And I press "Update user"
    Then I should see "User role was successfully updated"
    And I should see "merchant"

  Scenario: A student cannot access role management
    Given a tenant named "NYU Tandon" exists
    And a student named "Sam Student" with email "student@nyu.edu" belongs to "NYU Tandon"
    And I am logged in to Uni Pay as "student@nyu.edu"
    When I visit "/admin/users"
    Then I should be redirected to the home page

  Scenario: An administrator moves a student to the VIP plan and back
    Given a tenant named "NYU Tandon" exists
    And an admin named "Ada Admin" with email "admin@nyu.edu" belongs to "NYU Tandon"
    And a student named "Sam Student" with email "student@nyu.edu" belongs to "NYU Tandon"
    And I am logged in to Uni Pay as "admin@nyu.edu"
    When I follow "Manage users"
    And I follow "Edit Sam Student"
    And I select "VIP" as the plan
    And I press "Update user"
    Then I should see "Sam Student is now on the VIP plan."
    And I should see "Sam Student (student · VIP)"
    When I follow "Edit Sam Student"
    And I select "Free" as the plan
    And I press "Update user"
    Then I should see "Sam Student is now on the Free plan."
