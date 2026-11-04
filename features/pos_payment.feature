
@wip
Feature: Proximity-based POS payments

  Scenario: Customer pays a nearby verified POS terminal
    Given a verified POS terminal is active nearby
    And the customer has selected the POS terminal
    When the customer initiates a payment of 12 dollars
    And the payment is approved
    Then the payment status should be "succeeded"
    And the POS terminal should show the payment as received

  Scenario: Customer cannot pay an expired POS session
    Given a POS terminal session has expired
    When the customer attempts to pay that POS terminal
    Then the payment should not be initiated
    And the customer should see that the session has expired
