require "rails_helper"

RSpec.describe Sendgrid::MailClient do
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
  let(:response) do
    Twilio::HttpTransport::Response.new(code: 202, body: "", headers: { "x-message-id" => "msg_abc" })
  end
  let(:client) do
    described_class.new(api_key: "SG.test", from_email: "receipts@example.com", from_name: "Uni Pay",
                        transport: transport)
  end

  def send_receipt
    client.send_mail(to: "student@nyu.edu", subject: "Your receipt", body: "<p>Thanks</p>")
  end

  it "posts to SendGrid's v3 Mail Send endpoint with the API key as a bearer token" do
    send_receipt

    expect(transport.calls.last).to include(url: "https://api.sendgrid.com/v3/mail/send", bearer: "SG.test")
  end

  it "sends the recipient, sender, subject and HTML body in SendGrid's shape" do
    send_receipt

    expect(transport.calls.last[:json]).to eq(
      personalizations: [ { to: [ { email: "student@nyu.edu" } ] } ],
      from: { email: "receipts@example.com", name: "Uni Pay" },
      subject: "Your receipt",
      content: [ { type: "text/html", value: "<p>Thanks</p>" } ]
    )
  end

  it "returns the X-Message-Id SendGrid uses in its delivery webhooks" do
    expect(send_receipt.message_id).to eq("msg_abc")
  end

  context "when SendGrid refuses the email" do
    let(:response) do
      Twilio::HttpTransport::Response.new(
        code: 403, body: { errors: [ { message: "The from address does not match a verified Sender Identity" } ] }.to_json
      )
    end

    it "raises with the status and SendGrid's first error message" do
      expect { send_receipt }.to raise_error(Sendgrid::MailClient::DeliveryError, /HTTP 403.*verified Sender Identity/)
    end
  end
end
