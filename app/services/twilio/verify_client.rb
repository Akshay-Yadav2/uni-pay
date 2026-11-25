module Twilio
  # Sends and checks one-time codes through Twilio Verify. Unlike the plain SMS
  # client, Twilio generates the code itself, which is the only way a trial
  # account may text a verification code.
  class VerifyClient
    class DeliveryError < StandardError; end

    Verification = Struct.new(:sid)

    def initialize(account_sid:, auth_token:, service_sid:, transport: HttpTransport.new)
      @account_sid = account_sid
      @auth_token = auth_token
      @base_url = "https://verify.twilio.com/v2/Services/#{service_sid}"
      @transport = transport
    end

    def issues_own_codes?
      true
    end

    def start_verification(to:)
      response = post("Verifications", "To" => to, "Channel" => "sms")
      raise_failure(response) unless response.success?

      Verification.new(response.json.fetch("sid"))
    end

    # Twilio answers 404 once a verification is approved, expired or out of
    # attempts, so there is nothing left to approve: that is a wrong code, not
    # an outage.
    def check_code(to:, code:)
      response = post("VerificationCheck", "To" => to, "Code" => code.to_s)
      return false if response.code == 404
      raise_failure(response) unless response.success?

      response.json["status"] == "approved"
    end

    private

    def post(path, form)
      @transport.post("#{@base_url}/#{path}", username: @account_sid, password: @auth_token, form: form)
    end

    def raise_failure(response)
      data = response.json
      raise DeliveryError, "Twilio Verify HTTP #{response.code}: #{data['message'] || 'no error message'} (code #{data['code']})"
    end
  end
end
