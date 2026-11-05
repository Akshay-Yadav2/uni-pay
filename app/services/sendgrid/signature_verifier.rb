module Sendgrid
  # Verifies the signature SendGrid puts on every event webhook post.
  #
  # The signed string is "#{timestamp}#{raw_body}", keyed with the webhook
  # signing key. The timestamp is part of the signed material and is rejected
  # outside a ten minute window, so a captured post cannot be replayed later.
  class SignatureVerifier
    TIMESTAMP_TOLERANCE = 10.minutes

    # Injected by the test suites; set from credentials in real environments.
    class << self
      attr_writer :signing_key

      def signing_key
        @signing_key || ENV.fetch("SENDGRID_WEBHOOK_SIGNING_KEY", nil)
      end
    end

    def initialize(payload:, signature:, timestamp:)
      @payload = payload
      @signature = signature
      @timestamp = timestamp
    end

    def valid?
      return false if self.class.signing_key.blank?
      return false if @signature.blank? || @timestamp.blank?
      return false if stale?

      secure_match?
    end

    private

    def stale?
      Time.zone.at(@timestamp.to_i) < TIMESTAMP_TOLERANCE.ago
    end

    def secure_match?
      ActiveSupport::SecurityUtils.secure_compare(@signature.to_s, expected_signature)
    end

    def expected_signature
      OpenSSL::HMAC.hexdigest("SHA256", self.class.signing_key, "#{@timestamp}#{@payload}")
    end
  end
end
