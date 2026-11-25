require "base64"

module Sendgrid
  # Verifies the signature SendGrid puts on every event webhook post.
  #
  # SendGrid signs "#{timestamp}#{raw_body}" with ECDSA P-256 and sends the
  # base64 signature and the timestamp as headers; we check it against the
  # public key SendGrid shows under Mail Settings > Signed Event Webhook. The
  # timestamp is part of the signed material and is rejected outside a ten
  # minute window, so a captured post cannot be replayed later.
  class SignatureVerifier
    TIMESTAMP_TOLERANCE = 10.minutes

    # Tests inject a key; real environments read SENDGRID_WEBHOOK_PUBLIC_KEY.
    class << self
      attr_writer :public_key

      def public_key
        @public_key || ENV.fetch("SENDGRID_WEBHOOK_PUBLIC_KEY", nil)
      end

      # Trusts another key for the length of the block, then puts back exactly
      # what was injected before (used by the feature 18 demo task).
      def using_public_key(key)
        previous = @public_key
        @public_key = key
        yield
      ensure
        @public_key = previous
      end
    end

    def initialize(payload:, signature:, timestamp:)
      @payload = payload
      @signature = signature
      @timestamp = timestamp
    end

    def valid?
      return false if self.class.public_key.blank?
      return false if @signature.blank? || @timestamp.blank?
      return false if stale?

      signature_matches?
    end

    private

    def stale?
      Time.zone.at(@timestamp.to_i) < TIMESTAMP_TOLERANCE.ago
    end

    # A malformed key or signature is simply not valid, never an error.
    def signature_matches?
      key = OpenSSL::PKey.read(Base64.decode64(self.class.public_key))
      key.verify(OpenSSL::Digest.new("SHA256"), Base64.decode64(@signature), "#{@timestamp}#{@payload}")
    rescue OpenSSL::PKey::PKeyError, ArgumentError
      false
    end
  end
end
