# Picks the SMS and email clients from the environment. With every Twilio key
# set, messages really go out; otherwise they are written to the log so the app
# still works for teammates who have no keys. Tests inject their own fakes.
module MessagingClients
  VERIFY_KEYS = %w[TWILIO_ACCOUNT_SID TWILIO_AUTH_TOKEN TWILIO_VERIFY_SERVICE_SID].freeze
  SMS_KEYS = %w[TWILIO_ACCOUNT_SID TWILIO_AUTH_TOKEN TWILIO_FROM_NUMBER].freeze
  SENDGRID_KEYS = %w[SENDGRID_API_KEY SENDGRID_FROM_EMAIL].freeze
  GMAIL_KEYS = %w[GMAIL_ADDRESS GMAIL_APP_PASSWORD].freeze
  EMAIL_KEYS = %w[TWILIO_ACCOUNT_SID TWILIO_AUTH_TOKEN TWILIO_EMAIL_FROM].freeze
  EMAIL_FROM_NAME = "Uni Pay".freeze

  # Stands in for both real clients and answers the same way they do.
  class LoggingClient
    Message = Struct.new(:sid)
    Sent = Struct.new(:message_id)

    def initialize(logger: Rails.logger, reveal: Rails.env.development?)
      @logger = logger
      @reveal = reveal
    end

    def deliver(to:, body:)
      log("SMS to #{to}", body)
      Message.new(log_id)
    end

    def send_mail(to:, subject:, body:)
      log("Email to #{to}: #{subject}", body)
      Sent.new(log_id)
    end

    private

    def log(summary, body)
      @logger.info("[messaging] Twilio not configured, not sent. #{summary}")
      @logger.info("[messaging] #{body}") if @reveal
    end

    def log_id
      "LOG#{SecureRandom.hex(8)}"
    end
  end

  # Verify first: on a Twilio trial it is the only way to text a code.
  def self.sms(env = ENV)
    if configured?(env, VERIFY_KEYS)
      return Twilio::VerifyClient.new(account_sid: env["TWILIO_ACCOUNT_SID"], auth_token: env["TWILIO_AUTH_TOKEN"],
                                      service_sid: env["TWILIO_VERIFY_SERVICE_SID"])
    end
    return LoggingClient.new unless configured?(env, SMS_KEYS)

    Twilio::SmsClient.new(account_sid: env["TWILIO_ACCOUNT_SID"], auth_token: env["TWILIO_AUTH_TOKEN"],
                          from: env["TWILIO_FROM_NUMBER"])
  end

  # SendGrid first, as the spec names it; then Gmail SMTP for teams without a
  # SendGrid account; Twilio Email last, since a trial only sends fixed templates.
  def self.email(env = ENV)
    if configured?(env, SENDGRID_KEYS)
      return Sendgrid::MailClient.new(api_key: env["SENDGRID_API_KEY"], from_email: env["SENDGRID_FROM_EMAIL"],
                                      from_name: EMAIL_FROM_NAME)
    end
    if configured?(env, GMAIL_KEYS)
      return SmtpMailClient.gmail(address: env["GMAIL_ADDRESS"], app_password: env["GMAIL_APP_PASSWORD"],
                                  from_name: EMAIL_FROM_NAME)
    end
    return LoggingClient.new unless configured?(env, EMAIL_KEYS)

    Twilio::EmailClient.new(account_sid: env["TWILIO_ACCOUNT_SID"], auth_token: env["TWILIO_AUTH_TOKEN"],
                            from_address: env["TWILIO_EMAIL_FROM"], from_name: EMAIL_FROM_NAME)
  end

  def self.install!(env = ENV)
    Twilio::VerificationSender.client = sms(env)
    Sendgrid::ReceiptDelivery.client = email(env)
  end

  def self.configured?(env, keys)
    keys.all? { |key| env[key].present? }
  end
end
