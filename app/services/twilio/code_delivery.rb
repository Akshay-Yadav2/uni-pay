module Twilio
  # Gets a one-time code to a phone. With Twilio Verify, Twilio makes the code
  # and the result carries no code; otherwise the code is generated here and
  # texted with the caller's wording. Raises if the provider refuses.
  class CodeDelivery
    Sent = Struct.new(:sid, :code)

    def initialize(client)
      @client = client
    end

    def call(to:, message:)
      if provider_issues_codes?
        Sent.new(@client.start_verification(to: to).sid, nil)
      else
        code = format("%06d", SecureRandom.random_number(1_000_000))
        Sent.new(@client.deliver(to: to, body: message.call(code)).sid, code)
      end
    end

    private

    def provider_issues_codes?
      @client.respond_to?(:issues_own_codes?) && @client.issues_own_codes?
    end
  end
end
