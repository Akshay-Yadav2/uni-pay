# Helpers for posting SendGrid event webhooks at the app the way SendGrid would.
#
# Signs the way SendGrid does: ECDSA P-256 over "#{timestamp}#{payload}". The
# scenarios use a throwaway key pair and give the app its public key below.
module WebhookHelpers
  SIGNER = Sendgrid::EventSigner.generate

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
    SIGNER.sign(payload, timestamp.to_i)
  end
end

World(WebhookHelpers)

Before do
  Sendgrid::SignatureVerifier.public_key = WebhookHelpers::SIGNER.public_key
end

After do
  Sendgrid::SignatureVerifier.public_key = nil
end
