require "base64"

module Sendgrid
  # Signs an event webhook post exactly the way SendGrid does: an ECDSA P-256
  # signature over "#{timestamp}#{raw_body}", base64 encoded. SendGrid keeps
  # the private key and shows us the public one; this class exists so the
  # tests and the demo task can produce posts the real verifier accepts.
  class EventSigner
    CURVE = "prime256v1".freeze

    def self.generate
      new(OpenSSL::PKey::EC.generate(CURVE).to_pem)
    end

    def initialize(private_key_pem)
      @key = OpenSSL::PKey::EC.new(private_key_pem)
    end

    def sign(payload, timestamp)
      Base64.strict_encode64(@key.sign(OpenSSL::Digest.new("SHA256"), "#{timestamp}#{payload}"))
    end

    # Base64 DER, the form SendGrid shows under "Signed Event Webhook".
    def public_key
      Base64.strict_encode64(@key.public_to_der)
    end

    def private_key_pem
      @key.to_pem
    end
  end
end
