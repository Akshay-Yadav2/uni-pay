Feature: Tenant creation
  As a system administrator
  I want to create campus tenants
  So that each campus can use an isolated PayDrop environment

  Scenario: An administrator creates a campus tenant
    Given the following NYU Pay users exist:
      | name       | email          | role  |
      | Ada Admin  | admin@nyu.edu  | admin |
    And I am logged in to NYU Pay as "admin@nyu.edu"
    When I follow "Manage Tenants"
    And I follow "New Tenant"
    And I fill in "Campus name" with "NYU Tandon"
    And I press "Create Tenant"
    Then I should see "Tenant was successfully created"
    And I should see "NYU Tandon"

  Scenario: A signed-out visitor cannot create a campus tenant
    When I visit "/admin/tenants/new"
    Then I should be on the sign in page
