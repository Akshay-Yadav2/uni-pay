require "rails_helper"

RSpec.describe MessagingClients do
  let(:configured) do
    {
      "TWILIO_ACCOUNT_SID" => "AC_test",
      "TWILIO_AUTH_TOKEN" => "secret",
      "TWILIO_FROM_NUMBER" => "+15005550006",
      "TWILIO_EMAIL_FROM" => "AC_test@twilio.email"
    }
  end

  describe ".sms" do
    it "prefers Twilio Verify when a Verify service is configured" do
      expect(described_class.sms(configured.merge("TWILIO_VERIFY_SERVICE_SID" => "VA_test")))
        .to be_a(Twilio::VerifyClient)
    end

    it "uses the real Twilio client when every SMS key is set" do
      expect(described_class.sms(configured)).to be_a(Twilio::SmsClient)
    end

    it "falls back to the logging client when a key is missing" do
      expect(described_class.sms(configured.except("TWILIO_FROM_NUMBER"))).to be_a(MessagingClients::LoggingClient)
    end

    it "treats a blank key the same as a missing one" do
      expect(described_class.sms(configured.merge("TWILIO_AUTH_TOKEN" => ""))).to be_a(MessagingClients::LoggingClient)
    end
  end

  describe ".email" do
    let(:sendgrid) { { "SENDGRID_API_KEY" => "SG.test", "SENDGRID_FROM_EMAIL" => "receipts@example.com" } }

    it "prefers SendGrid when its key and sender are set" do
      expect(described_class.email(configured.merge(sendgrid))).to be_a(Sendgrid::MailClient)
    end

    it "uses Gmail SMTP when an address and app password are set" do
      gmail = { "GMAIL_ADDRESS" => "nyupay.demo@gmail.com", "GMAIL_APP_PASSWORD" => "abcdefghijklmnop" }

      expect(described_class.email(configured.merge(gmail))).to be_a(SmtpMailClient)
    end

    it "still prefers SendGrid over Gmail when both are set" do
      gmail = { "GMAIL_ADDRESS" => "nyupay.demo@gmail.com", "GMAIL_APP_PASSWORD" => "abcdefghijklmnop" }

      expect(described_class.email(configured.merge(sendgrid).merge(gmail))).to be_a(Sendgrid::MailClient)
    end

    it "does not use SendGrid without a verified sender address" do
      expect(described_class.email(configured.merge(sendgrid.except("SENDGRID_FROM_EMAIL"))))
        .to be_a(Twilio::EmailClient)
    end

    it "uses the real Twilio email client when every email key is set" do
      expect(described_class.email(configured)).to be_a(Twilio::EmailClient)
    end

    it "falls back to the logging client without a sender address" do
      expect(described_class.email(configured.except("TWILIO_EMAIL_FROM"))).to be_a(MessagingClients::LoggingClient)
    end
  end

  describe ".install!" do
    after do
      Twilio::VerificationSender.client = nil
      Sendgrid::ReceiptDelivery.client = nil
    end

    it "hands the clients to the SMS and receipt senders" do
      described_class.install!(configured)

      expect(Twilio::VerificationSender.client).to be_a(Twilio::SmsClient)
      expect(Sendgrid::ReceiptDelivery.client).to be_a(Twilio::EmailClient)
    end
  end

  describe MessagingClients::LoggingClient do
    let(:output) { StringIO.new }
    let(:logger) { Logger.new(output) }

    it "answers deliver like the SMS client does, so callers need no special case" do
      expect(described_class.new(logger: logger).deliver(to: "+19295550100", body: "hi").sid).to start_with("LOG")
    end

    it "answers send_mail like the email client does" do
      expect(described_class.new(logger: logger).send_mail(to: "a@nyu.edu", subject: "s", body: "b").message_id)
        .to start_with("LOG")
    end

    it "logs the message body when asked to reveal it, so a developer can read the code" do
      described_class.new(logger: logger, reveal: true).deliver(to: "+19295550100", body: "code 123456")

      expect(output.string).to include("code 123456")
    end

    it "keeps the body out of the log otherwise" do
      described_class.new(logger: logger, reveal: false).deliver(to: "+19295550100", body: "code 123456")

      expect(output.string).not_to include("123456")
    end
  end
end
