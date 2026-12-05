Feature: Upgrade to VIP
  As a Free student
  I want to upgrade to NYU Violet VIP with my credits or a card
  So that I can send more each day without paying the platform fee

  Background:
    Given the following NYU Pay users exist:
      | name           | email           | role    | tier | balance |
      | Fiona Free     | ff1000@nyu.edu  | student | free | 300     |
      | Jayant Katiyar | jk7425@nyu.edu  | student | vip  | 600     |
      | Abhigam Shah   | as23662@nyu.edu | student | free | 50      |

  # ---------- Story 1: Upgrade with credits ----------

  Scenario: Free student upgrades to VIP with enough credits
    Given I am logged in to NYU Pay as "ff1000@nyu.edu"
    When I visit the membership page
    And I press "Pay 200 credits"
    Then I should see "Welcome to NYU Violet VIP"
    And the NYU Pay tier of "ff1000@nyu.edu" should be "vip"
    And the NYU Pay balance of "ff1000@nyu.edu" should be 100 credits

  Scenario: The upgrade shows up in the wallet
    Given I am logged in to NYU Pay as "ff1000@nyu.edu"
    When I upgrade to VIP
    Then the latest wallet entry for "ff1000@nyu.edu" should be "VIP upgrade" for -200 credits

  Scenario: The tier change is written to the audit log
    Given I am logged in to NYU Pay as "ff1000@nyu.edu"
    When I upgrade to VIP
    Then the audit log should show "ff1000@nyu.edu" changing tier from "free" to "vip"

  Scenario: A new VIP can send more than the Free limit right away
    Given I am logged in to NYU Pay as "ff1000@nyu.edu"
    When I upgrade to VIP
    And I send 100 credits to "Abhigam Shah"
    Then I should see "Sent 100 credits to Abhigam"
    And the NYU Pay balance of "ff1000@nyu.edu" should be 0 credits

  # ---------- Story 2: Not enough credits ----------

  Scenario: Free student without enough credits cannot upgrade
    Given I am logged in to NYU Pay as "ff1000@nyu.edu"
    And the NYU Pay balance of "ff1000@nyu.edu" is 150 credits
    When I upgrade to VIP
    Then I should see "You need 200 credits to upgrade to VIP"
    And the NYU Pay tier of "ff1000@nyu.edu" should be "free"
    And the NYU Pay balance of "ff1000@nyu.edu" should be 150 credits

  Scenario: Free student with exactly 200 credits can upgrade
    Given I am logged in to NYU Pay as "ff1000@nyu.edu"
    And the NYU Pay balance of "ff1000@nyu.edu" is 200 credits
    When I upgrade to VIP
    Then I should see "Welcome to NYU Violet VIP"
    And the NYU Pay tier of "ff1000@nyu.edu" should be "vip"
    And the NYU Pay balance of "ff1000@nyu.edu" should be 0 credits

  Scenario: Visitor who is not signed in is sent to sign in
    Given I am not signed in
    When I visit the membership page
    Then I should be on the sign in page

  # ---------- Story 3: Membership page ----------

  Scenario: Free student sees their plan and the VIP benefits
    Given I am logged in to NYU Pay as "ff1000@nyu.edu"
    When I visit the membership page
    Then I should see "Your plan: Free"
    And I should see "500 credits a day"
    And I should see "No platform fee"
    And I should see "200 credits"
    And I should see "Pay $1.99 with card"
    And I should see "Less than a subway ride"

  Scenario: VIP student cannot upgrade again
    Given I am logged in to NYU Pay as "jk7425@nyu.edu"
    When I visit the membership page
    Then I should see "Your plan: NYU Violet VIP"
    And I should not see a "Pay 200 credits" button
    And I should not see a "Pay $1.99 with card" button
    And the NYU Pay balance of "jk7425@nyu.edu" should be 600 credits

  # ---------- Story 4: Pay by card with Stripe ----------

  Scenario: Free student is sent to Stripe Checkout to pay by card
    Given I am logged in to NYU Pay as "ff1000@nyu.edu"
    And card payments are set up
    When I choose to pay for VIP by card
    Then I should be sent to Stripe Checkout

  Scenario: Free student becomes VIP once Stripe confirms the card payment
    Given I am logged in to NYU Pay as "ff1000@nyu.edu"
    And card payments are set up
    When I choose to pay for VIP by card
    And Stripe confirms the card payment from "ff1000@nyu.edu"
    Then I should see "Welcome to NYU Violet VIP"
    And the NYU Pay tier of "ff1000@nyu.edu" should be "vip"
    And the NYU Pay balance of "ff1000@nyu.edu" should be 300 credits

  Scenario: Student who backs out of Stripe stays on Free
    Given I am logged in to NYU Pay as "ff1000@nyu.edu"
    And card payments are set up
    When I choose to pay for VIP by card
    And I back out of Stripe Checkout
    Then I should see "Payment canceled. You weren't charged."
    And the NYU Pay tier of "ff1000@nyu.edu" should be "free"
