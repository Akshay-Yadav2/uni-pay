# Captures outbound SMS instead of calling Twilio, so the BDD scenarios never
# touch the network. The step definitions read FakeTwilio.messages to assert on
# what would have been sent.
module FakeTwilio
  Message = Struct.new(:to, :body, :sid)

  class ApiError < StandardError; end

  class << self
    attr_accessor :failing

    def messages
      @messages ||= []
    end

    def deliver(to:, body:)
      raise ApiError, 'HTTP 503 from Twilio (code 20429)' if failing

      Message.new(to, body, "SM#{SecureRandom.hex(16)}").tap { |m| messages << m }
    end

    def last_code
      messages.last&.body.to_s[/\d{6}/]
    end

    def reset!
      @messages = []
      self.failing = false
    end
  end
end

Before do
  FakeTwilio.reset!
  Twilio::VerificationSender.client = FakeTwilio
end

After do
  Twilio::VerificationSender.client = nil
end
