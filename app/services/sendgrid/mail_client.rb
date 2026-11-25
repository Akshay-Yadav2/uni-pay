module Sendgrid
  # Sends an email through SendGrid's v3 Mail Send API. SendGrid accepts the
  # message with a 202 and an X-Message-Id header, which its delivery webhooks
  # later quote back as sg_message_id.
  class MailClient
    class DeliveryError < StandardError; end

    Sent = Struct.new(:message_id)

    ENDPOINT = "https://api.sendgrid.com/v3/mail/send".freeze

    def initialize(api_key:, from_email:, from_name:, transport: Twilio::HttpTransport.new)
      @api_key = api_key
      @from = { email: from_email, name: from_name }
      @transport = transport
    end

    def send_mail(to:, subject:, body:)
      response = @transport.post(ENDPOINT, bearer: @api_key, json: {
        personalizations: [ { to: [ { email: to } ] } ],
        from: @from,
        subject: subject,
        content: [ { type: "text/html", value: body } ]
      })

      unless response.success?
        message = response.json.dig("errors", 0, "message") || "no error message"
        raise DeliveryError, "SendGrid HTTP #{response.code}: #{message}"
      end

      Sent.new(response.headers.to_h["x-message-id"])
    end
  end
end
