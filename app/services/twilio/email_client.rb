module Twilio
  # Sends transactional email through Twilio's Communications API
  # (POST https://comms.twilio.com/v1/Emails), using the same account SID and
  # auth token as SMS. Twilio accepts the send asynchronously with a 202.
  class EmailClient
    class DeliveryError < StandardError; end

    Sent = Struct.new(:message_id)

    ENDPOINT = "https://comms.twilio.com/v1/Emails".freeze

    def initialize(account_sid:, auth_token:, from_address:, from_name:, transport: HttpTransport.new)
      @account_sid = account_sid
      @auth_token = auth_token
      @from = { address: from_address, name: from_name }
      @transport = transport
    end

    def send_mail(to:, subject:, body:)
      response = @transport.post(
        ENDPOINT,
        username: @account_sid,
        password: @auth_token,
        json: { from: @from, to: [ { address: to } ], content: { subject: subject, html: body } }
      )
      data = parse(response.body)

      unless (200..299).cover?(response.code)
        raise DeliveryError, "Twilio Email HTTP #{response.code}: #{data['message'] || 'no error message'}"
      end

      Sent.new(data["operationId"])
    end

    private

    def parse(body)
      JSON.parse(body)
    rescue JSON::ParserError
      {}
    end
  end
end
