require "rails_helper"

RSpec.describe Twilio::SmsClient do
  # Records the request instead of opening a socket, and answers with a canned response.
  let(:transport) do
    Class.new do
      attr_reader :calls, :response

      def initialize(response)
        @response = response
        @calls = []
      end

      def post(url, **options)
        @calls << options.merge(url: url)
        response
      end
    end.new(response)
  end
  let(:response) { Twilio::HttpTransport::Response.new(code: 201, body: { sid: "SM123", status: "queued" }.to_json) }
  let(:client) do
    described_class.new(account_sid: "AC_test", auth_token: "secret", from: "+15005550006", transport: transport)
  end

  it "posts the message to the account's Messages endpoint" do
    client.deliver(to: "+19295550100", body: "Your code is 123456")

    call = transport.calls.last
    expect(call[:url]).to eq("https://api.twilio.com/2010-04-01/Accounts/AC_test/Messages.json")
    expect(call[:form]).to eq("To" => "+19295550100", "From" => "+15005550006", "Body" => "Your code is 123456")
  end

  it "authenticates with the account SID and auth token" do
    client.deliver(to: "+19295550100", body: "hi")

    expect(transport.calls.last).to include(username: "AC_test", password: "secret")
  end

  it "returns the message sid Twilio assigned" do
    expect(client.deliver(to: "+19295550100", body: "hi").sid).to eq("SM123")
  end

  context "when Twilio rejects the message" do
    let(:response) do
      Twilio::HttpTransport::Response.new(
        code: 400, body: { code: 21_608, message: "The number is unverified." }.to_json
      )
    end

    it "raises with Twilio's own error code and message" do
      expect { client.deliver(to: "+19295550100", body: "hi") }
        .to raise_error(Twilio::SmsClient::DeliveryError, /HTTP 400.*unverified.*21608/)
    end
  end

  context "when Twilio answers with something that is not JSON" do
    let(:response) { Twilio::HttpTransport::Response.new(code: 502, body: "<html>Bad Gateway</html>") }

    it "still raises a DeliveryError rather than a parser error" do
      expect { client.deliver(to: "+19295550100", body: "hi") }
        .to raise_error(Twilio::SmsClient::DeliveryError, /HTTP 502/)
    end
  end
end
