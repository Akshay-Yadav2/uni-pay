module Sendgrid
  # Verifies the ECDSA signature SendGrid puts on every event webhook post.
  #
  # NOT FINISHED. The signed payload is "#{timestamp}#{raw_body}" and the key is
  # the base64 DER public key from the SendGrid dashboard, but the key loading and
  # the OpenSSL::PKey::EC verify call are still to be written, so this returns
  # false for everything right now. That makes the signed scenarios fail at the
  # 403, which is the expected red state for this assignment.
  class SignatureVerifier
    TIMESTAMP_TOLERANCE = 10.minutes

    def initialize(payload:, signature:, timestamp:)
      @payload = payload
      @signature = signature
      @timestamp = timestamp
    end

    def valid?
      return false if @signature.blank? || @timestamp.blank?
      return false if stale?

      verify_ecdsa
    end

    private

    def stale?
      Time.at(@timestamp.to_i) < TIMESTAMP_TOLERANCE.ago
    end

    def verify_ecdsa
      # TODO: load ENV['SENDGRID_WEBHOOK_PUBLIC_KEY'], build an
      # OpenSSL::PKey::EC and verify the base64 signature over
      # "#{@timestamp}#{@payload}".
      false
    end
  end
end
