
@wip
Feature: Payment receipt confirmation

  Scenario: Receiver sees a successful payment
    Given a customer has initiated a payment of 12 dollars
    When the payment is approved
    Then the payment status should be "succeeded"
    And the receiver should see the payment as received

  Scenario: Receiver does not receive a declined payment
    Given a customer has initiated a payment of 12 dollars
    When the payment is declined
    Then the payment status should be "failed"
    And the receiver should not see the payment as received
