require "rails_helper"

RSpec.describe Twilio::VerifyClient do
  let(:transport) do
    Class.new do
      attr_reader :calls
      attr_accessor :response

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
  let(:response) { Twilio::HttpTransport::Response.new(code: 201, body: { sid: "VE123", status: "pending" }.to_json) }
  let(:client) do
    described_class.new(account_sid: "AC_test", auth_token: "secret", service_sid: "VA_test", transport: transport)
  end

  it "says Twilio issues the codes, so the app must not generate its own" do
    expect(client.issues_own_codes?).to be(true)
  end

  describe "#start_verification" do
    it "asks the Verify service to text a code to the number" do
      client.start_verification(to: "+19295550100")

      call = transport.calls.last
      expect(call[:url]).to eq("https://verify.twilio.com/v2/Services/VA_test/Verifications")
      expect(call[:form]).to eq("To" => "+19295550100", "Channel" => "sms")
      expect(call).to include(username: "AC_test", password: "secret")
    end

    it "returns the verification sid" do
      expect(client.start_verification(to: "+19295550100").sid).to eq("VE123")
    end

    context "when Twilio refuses" do
      let(:response) do
        Twilio::HttpTransport::Response.new(code: 403, body: { code: 60_410, message: "Number blocked" }.to_json)
      end

      it "raises with Twilio's code and message" do
        expect { client.start_verification(to: "+19295550100") }
          .to raise_error(Twilio::VerifyClient::DeliveryError, /HTTP 403.*Number blocked.*60410/)
      end
    end
  end

  describe "#check_code" do
    def check(status_code, body)
      transport.response = Twilio::HttpTransport::Response.new(code: status_code, body: body.to_json)
      client.check_code(to: "+19295550100", code: "123456")
    end

    it "sends the number and code to VerificationCheck" do
      check(200, status: "approved")

      call = transport.calls.last
      expect(call[:url]).to eq("https://verify.twilio.com/v2/Services/VA_test/VerificationCheck")
      expect(call[:form]).to eq("To" => "+19295550100", "Code" => "123456")
    end

    it "is true when Twilio approves the code" do
      expect(check(200, status: "approved")).to be(true)
    end

    it "is false when the code is wrong" do
      expect(check(200, status: "pending")).to be(false)
    end

    it "is false when Twilio has no pending verification left to check" do
      expect(check(404, code: 20_404, message: "The requested resource was not found")).to be(false)
    end

    it "raises when Twilio itself is failing, rather than calling the code wrong" do
      expect { check(503, message: "Service Unavailable") }.to raise_error(Twilio::VerifyClient::DeliveryError, /503/)
    end
  end
end
