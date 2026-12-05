Feature: SendGrid delivery-status webhooks
  As a support admin
  I want receipts to record what SendGrid says happened to the email
  So that I can tell a student whether their receipt actually arrived

  Background:
    Given a tenant "NYU Tandon"
    And a student "Riyansh Sachdev" with the email "rs10248@nyu.edu"
    And a sent receipt with the SendGrid message id "msg-abc-123" for that student

  # Happy path
  Scenario: A delivered event marks the receipt delivered
    When SendGrid posts a signed "delivered" event for "msg-abc-123"
    Then the response status should be 200
    And the receipt for "msg-abc-123" should have delivery status "delivered"
    And a delivery event should be recorded for "msg-abc-123"

  Scenario: A batch of events updates every receipt it refers to
    Given a sent receipt with the SendGrid message id "msg-def-456" for that student
    When SendGrid posts a signed batch with a "delivered" event for "msg-abc-123" and a "deferred" event for "msg-def-456"
    Then the response status should be 200
    And the receipt for "msg-abc-123" should have delivery status "delivered"
    And the receipt for "msg-def-456" should have delivery status "deferred"

  Scenario: A hard bounce suppresses the address
    When SendGrid posts a signed "bounce" event for "msg-abc-123" with reason "550 mailbox unavailable"
    Then the receipt for "msg-abc-123" should have delivery status "bounced"
    And the address "rs10248@nyu.edu" should be suppressed
    And I should see "Please update your email address" on the wallet page

  # Sad path
  Scenario: An unsigned webhook post is rejected
    When an unsigned "delivered" event is posted for "msg-abc-123"
    Then the response status should be 403
    And the receipt for "msg-abc-123" should have delivery status "unknown"
    And no delivery event should be recorded

  Scenario: A post with an invalid signature is rejected and logged
    When a "delivered" event for "msg-abc-123" is posted with the signature "not-a-real-signature"
    Then the response status should be 403
    And the audit log should record a rejected webhook post

  # Edge cases
  Scenario: An event for an unknown message id is ignored but acknowledged
    When SendGrid posts a signed "delivered" event for "msg-does-not-exist"
    Then the response status should be 200
    And no receipt should have changed

  Scenario: A replayed event with an old signature timestamp is rejected
    When SendGrid posts a signed "delivered" event for "msg-abc-123" timestamped 11 minutes ago
    Then the response status should be 403
    And the receipt for "msg-abc-123" should have delivery status "unknown"

  Scenario: A suppressed address is skipped when a new receipt is delivered
    Given the address "rs10248@nyu.edu" is already suppressed
    When a receipt email is delivered for that student
    Then the newest receipt should be marked "failed"
    And the newest receipt error should mention "address suppressed"

  # Story 1, criterion 3: the student can see what happened to their receipt
  Scenario: The student sees that their receipt was delivered
    When SendGrid posts a signed "delivered" event for "msg-abc-123"
    Then that student should see "Delivered" on the receipts page

  Scenario: The student sees that their receipt bounced
    When SendGrid posts a signed "bounce" event for "msg-abc-123" with reason "550 mailbox unavailable"
    Then that student should see "Bounced" on the receipts page
