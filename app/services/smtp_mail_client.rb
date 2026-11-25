require "net/smtp"

# Sends an email over SMTP. Used with Gmail and an app password when no
# SendGrid account is available; the receipt arrives the same way, but there
# are no SendGrid delivery webhooks for it.
class SmtpMailClient
  class DeliveryError < StandardError; end

  Sent = Struct.new(:message_id)

  GMAIL_SETTINGS = {
    address: "smtp.gmail.com",
    port: 587,
    authentication: :plain,
    enable_starttls_auto: true,
    open_timeout: 5,
    read_timeout: 10
  }.freeze

  SMTP_ERRORS = [ Net::SMTPError, IOError, SystemCallError, Timeout::Error, OpenSSL::SSL::SSLError ].freeze

  attr_reader :smtp_settings

  # Google shows app passwords in groups of four; the spaces are not part of it.
  def self.gmail(address:, app_password:, from_name:)
    new(from_address: address, from_name: from_name,
        smtp_settings: GMAIL_SETTINGS.merge(user_name: address, password: app_password.delete(" ")))
  end

  def initialize(from_address:, from_name:, delivery_method: :smtp, smtp_settings: {})
    @from = Mail::Address.new(from_address).tap { |address| address.display_name = from_name }.format
    @delivery_method = delivery_method
    @smtp_settings = smtp_settings
  end

  def send_mail(to:, subject:, body:)
    message = Mail.new
    message.from = @from
    message.to = to
    message.subject = subject
    message.content_type = "text/html; charset=UTF-8"
    message.body = body
    message.delivery_method(@delivery_method, @smtp_settings)
    message.deliver!

    Sent.new(message.message_id)
  rescue *SMTP_ERRORS => e
    raise DeliveryError, "SMTP: #{e.message.strip}"
  end
end
