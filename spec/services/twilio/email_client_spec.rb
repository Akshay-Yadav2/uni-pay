require "rails_helper"

RSpec.describe Twilio::EmailClient do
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
  let(:response) { Twilio::HttpTransport::Response.new(code: 202, body: { operationId: "op_123" }.to_json) }
  let(:client) do
    described_class.new(account_sid: "AC_test", auth_token: "secret",
                        from_address: "receipts@twilio.email", from_name: "NYU Pay", transport: transport)
  end

  def send_receipt
    client.send_mail(to: "student@nyu.edu", subject: "Your receipt", body: "<p>Thanks</p>")
  end

  it "posts JSON to the Twilio Emails endpoint with the account's credentials" do
    send_receipt

    expect(transport.calls.last).to include(
      url: "https://comms.twilio.com/v1/Emails", username: "AC_test", password: "secret"
    )
  end

  it "sends the sender, recipient, subject and HTML body in Twilio's shape" do
    send_receipt

    expect(transport.calls.last[:json]).to eq(
      from: { address: "receipts@twilio.email", name: "NYU Pay" },
      to: [ { address: "student@nyu.edu" } ],
      content: { subject: "Your receipt", html: "<p>Thanks</p>" }
    )
  end

  it "returns the operation id Twilio uses to track the send" do
    expect(send_receipt.message_id).to eq("op_123")
  end

  context "when Twilio refuses the email" do
    let(:response) do
      Twilio::HttpTransport::Response.new(code: 401, body: { message: "Authentication Error" }.to_json)
    end

    it "raises with the status and Twilio's message" do
      expect { send_receipt }.to raise_error(Twilio::EmailClient::DeliveryError, /HTTP 401.*Authentication Error/)
    end
  end
end
