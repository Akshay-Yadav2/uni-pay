module Twilio
  # Sends a text through Twilio's Programmable Messaging REST API.
  class SmsClient
    class DeliveryError < StandardError; end

    Message = Struct.new(:sid)

    def initialize(account_sid:, auth_token:, from:, transport: HttpTransport.new)
      @account_sid = account_sid
      @auth_token = auth_token
      @from = from
      @transport = transport
    end

    def deliver(to:, body:)
      response = @transport.post(
        "https://api.twilio.com/2010-04-01/Accounts/#{@account_sid}/Messages.json",
        username: @account_sid,
        password: @auth_token,
        form: { "To" => to, "From" => @from, "Body" => body }
      )
      data = parse(response.body)

      unless (200..299).cover?(response.code)
        raise DeliveryError, "Twilio HTTP #{response.code}: #{data['message'] || 'no error message'} (code #{data['code']})"
      end

      Message.new(data.fetch("sid"))
    end

    private

    def parse(body)
      JSON.parse(body)
    rescue JSON::ParserError
      {}
    end
  end
end
