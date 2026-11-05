# Helpers for posting SendGrid event webhooks at the app the way SendGrid would.
#
# Signs the way the app verifies: HMAC-SHA256 over "#{timestamp}#{payload}"
# with the webhook signing key, which is injected below for the scenarios.
module WebhookHelpers
  TEST_SIGNING_KEY = 'cucumber-test-signing-key'.freeze

  def post_sendgrid_events(events, signed: true, signature: nil, timestamp: Time.current)
    payload = events.to_json
    headers = { 'CONTENT_TYPE' => 'application/json' }

    if signed || signature
      headers['HTTP_X_TWILIO_EMAIL_EVENT_WEBHOOK_TIMESTAMP'] = timestamp.to_i.to_s
      headers['HTTP_X_TWILIO_EMAIL_EVENT_WEBHOOK_SIGNATURE'] =
        signature || test_signature(payload, timestamp)
    end

    page.driver.post(webhooks_sendgrid_events_path, payload, headers)
  end

  def sendgrid_event(message_id, event_type, reason: nil, occurred_at: Time.current)
    {
      'sg_message_id' => message_id,
      'event' => event_type,
      'email' => 'rs10248@nyu.edu',
      'timestamp' => occurred_at.to_i,
      'reason' => reason
    }.compact
  end

  private

  def test_signature(payload, timestamp)
    OpenSSL::HMAC.hexdigest('SHA256', TEST_SIGNING_KEY, "#{timestamp.to_i}#{payload}")
  end
end

World(WebhookHelpers)

Before do
  Sendgrid::SignatureVerifier.signing_key = WebhookHelpers::TEST_SIGNING_KEY
end

After do
  Sendgrid::SignatureVerifier.signing_key = nil
end
