Feature: PayDrop proximity transfer (VIP only)
  As an NYU Violet VIP student
  I want to send credits to a student standing next to me using PayDrop
  So that I can pay a friend back without looking up their NetID

  Background:
    Given the following Uni Pay users exist:
      | name         | email          | role    | tier | balance |
      | Akshay Yadav | ay3417@nyu.edu | student | vip  | 200     |
      | Maya Rao     | mr1234@nyu.edu | student | free | 50      |
      | Free Fred    | ff9999@nyu.edu | student | free | 100     |

  # ---------- Happy paths ----------

  Scenario: VIP student sends credits to a nearby student
    Given I am logged in to Uni Pay as "ay3417@nyu.edu"
    And "mr1234@nyu.edu" is 10 meters away from "ay3417@nyu.edu" on PayDrop
    When I visit the PayDrop page
    Then I should see "Maya Rao" in the PayDrop nearby list
    When I choose "Maya Rao" from the PayDrop nearby list
    And I fill in the PayDrop amount with "25"
    And I press "Send with PayDrop"
    Then I should see "Waiting for Maya Rao to confirm"
    When I enter the PayDrop code shown to "mr1234@nyu.edu"
    And I press "Confirm transfer"
    Then I should see "Sent 25 credits to Maya Rao"
    And the Uni Pay balance of "ay3417@nyu.edu" should be 175 credits
    And the Uni Pay balance of "mr1234@nyu.edu" should be 75 credits

  Scenario: VIP members pay no platform fee on PayDrop
    Given I am logged in to Uni Pay as "ay3417@nyu.edu"
    And "mr1234@nyu.edu" is 5 meters away from "ay3417@nyu.edu" on PayDrop
    When I send 40 credits to "Maya Rao" with PayDrop and confirm with the correct code
    Then I should see "Platform fee: 0 credits"
    And the Uni Pay balance of "ay3417@nyu.edu" should be 160 credits

  # ---------- Sad paths ----------

  Scenario: Free tier student cannot use PayDrop
    Given I am logged in to Uni Pay as "ff9999@nyu.edu"
    When I visit the PayDrop page
    Then I should see "PayDrop is available to NYU Violet VIP members only"
    And I should see an "Upgrade to VIP" link
    And I should not see the PayDrop nearby list

  Scenario: Wrong PayDrop code does not move any credits
    Given I am logged in to Uni Pay as "ay3417@nyu.edu"
    And "mr1234@nyu.edu" is 10 meters away from "ay3417@nyu.edu" on PayDrop
    And I have started a PayDrop of 25 credits to "Maya Rao"
    When I fill in the PayDrop code with "000000"
    And I press "Confirm transfer"
    Then I should see "Incorrect PayDrop code"
    And the Uni Pay balance of "ay3417@nyu.edu" should be 200 credits
    And the Uni Pay balance of "mr1234@nyu.edu" should be 50 credits

  Scenario: Sending more than my balance is rejected
    Given I am logged in to Uni Pay as "ay3417@nyu.edu"
    And "mr1234@nyu.edu" is 10 meters away from "ay3417@nyu.edu" on PayDrop
    When I visit the PayDrop page
    And I choose "Maya Rao" from the PayDrop nearby list
    And I fill in the PayDrop amount with "250"
    And I press "Send with PayDrop"
    Then I should see "Insufficient balance"
    And there should be no pending PayDrop transfers

  # ---------- Edge cases ----------

  Scenario: A student whose phone reads 40 meters away is still listed
    Given I am logged in to Uni Pay as "ay3417@nyu.edu"
    And "mr1234@nyu.edu" is 40 meters away from "ay3417@nyu.edu" on PayDrop
    When I visit the PayDrop page
    Then I should see "Maya Rao" in the PayDrop nearby list

  Scenario: A student more than 50 meters away is not listed
    Given I am logged in to Uni Pay as "ay3417@nyu.edu"
    And "mr1234@nyu.edu" is 80 meters away from "ay3417@nyu.edu" on PayDrop
    When I visit the PayDrop page
    Then I should not see "Maya Rao" in the PayDrop nearby list
    And I should see "No Uni Pay users nearby"

  Scenario: I never appear in my own nearby list
    Given I am logged in to Uni Pay as "ay3417@nyu.edu"
    And "ay3417@nyu.edu" is 0 meters away from "ay3417@nyu.edu" on PayDrop
    When I visit the PayDrop page
    Then I should not see "Akshay Yadav" in the PayDrop nearby list

  Scenario Outline: Invalid PayDrop amounts are rejected
    Given I am logged in to Uni Pay as "ay3417@nyu.edu"
    And "mr1234@nyu.edu" is 10 meters away from "ay3417@nyu.edu" on PayDrop
    When I visit the PayDrop page
    And I choose "Maya Rao" from the PayDrop nearby list
    And I fill in the PayDrop amount with "<amount>"
    And I press "Send with PayDrop"
    Then I should see "<message>"

    Examples:
      | amount | message                        |
      | 0      | Amount must be greater than 0  |
      | -5     | Amount must be greater than 0  |
      | 2.5    | Amount must be a whole number  |

  Scenario: PayDrop counts toward the 500 credit VIP daily limit
    Given I am logged in to Uni Pay as "ay3417@nyu.edu"
    And the Uni Pay balance of "ay3417@nyu.edu" is 1000 credits
    And "ay3417@nyu.edu" has already sent 480 credits today
    And "mr1234@nyu.edu" is 10 meters away from "ay3417@nyu.edu" on PayDrop
    When I visit the PayDrop page
    And I choose "Maya Rao" from the PayDrop nearby list
    And I fill in the PayDrop amount with "30"
    And I press "Send with PayDrop"
    Then I should see "Daily transfer limit of 500 credits reached"

  Scenario: PayDrop uses the configured VIP daily limit
    Given the VIP daily transfer limit is 100 credits
    And I am logged in to Uni Pay as "ay3417@nyu.edu"
    And the Uni Pay balance of "ay3417@nyu.edu" is 1000 credits
    And "ay3417@nyu.edu" has already sent 80 credits today
    And "mr1234@nyu.edu" is 10 meters away from "ay3417@nyu.edu" on PayDrop
    When I visit the PayDrop page
    And I choose "Maya Rao" from the PayDrop nearby list
    And I fill in the PayDrop amount with "30"
    And I press "Send with PayDrop"
    Then I should see "Daily transfer limit of 100 credits reached"

  Scenario: An expired PayDrop request cannot be confirmed
    Given I am logged in to Uni Pay as "ay3417@nyu.edu"
    And "mr1234@nyu.edu" is 10 meters away from "ay3417@nyu.edu" on PayDrop
    And I have started a PayDrop of 25 credits to "Maya Rao"
    And 3 minutes have passed since the PayDrop was started
    When I enter the PayDrop code shown to "mr1234@nyu.edu"
    And I press "Confirm transfer"
    Then I should see "This PayDrop request has expired"
    And the Uni Pay balance of "mr1234@nyu.edu" should be 50 credits

  Scenario: Three wrong codes cancel the PayDrop request
    Given I am logged in to Uni Pay as "ay3417@nyu.edu"
    And "mr1234@nyu.edu" is 10 meters away from "ay3417@nyu.edu" on PayDrop
    And I have started a PayDrop of 25 credits to "Maya Rao"
    When I enter the wrong PayDrop code 3 times
    Then I should see "PayDrop request cancelled after too many attempts"
    And the latest PayDrop transfer should have status "cancelled"

  # ---------- SMS check for large PayDrops (spec 2.3) ----------

  Scenario: A PayDrop over 100 credits also needs an SMS code
    Given I am logged in to Uni Pay as "ay3417@nyu.edu"
    And "ay3417@nyu.edu" has a verified phone number ending in "1234"
    And "mr1234@nyu.edu" is 10 meters away from "ay3417@nyu.edu" on PayDrop
    And I have started a PayDrop of 150 credits to "Maya Rao"
    When I enter the PayDrop code shown to "mr1234@nyu.edu"
    And I press "Confirm transfer"
    Then I should see "Code sent to ***-***-1234"
    And the Uni Pay balance of "ay3417@nyu.edu" should be 200 credits
    When I fill in "Verification code" with the code from the SMS
    And I press "Verify"
    Then I should see "Transfer completed"
    And the Uni Pay balance of "ay3417@nyu.edu" should be 50 credits
    And the Uni Pay balance of "mr1234@nyu.edu" should be 200 credits
    And the latest PayDrop transfer should have status "completed"

  Scenario: A PayDrop over 100 credits needs a verified phone number
    Given I am logged in to Uni Pay as "ay3417@nyu.edu"
    And "mr1234@nyu.edu" is 10 meters away from "ay3417@nyu.edu" on PayDrop
    When I visit the PayDrop page
    And I choose "Maya Rao" from the PayDrop nearby list
    And I fill in the PayDrop amount with "150"
    And I press "Send with PayDrop"
    Then I should see "Verify a phone number before sending PayDrops over 100 credits"
    And there should be no pending PayDrop transfers

