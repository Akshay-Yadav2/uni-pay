# Collects the mail that would have gone to SendGrid. Shared by the receipt and
# delivery-status features so neither one hits the network.
module FakeSendgrid
  Mail = Struct.new(:to, :subject, :body, :message_id)

  class ApiError < StandardError
    attr_reader :status

    def initialize(status)
      @status = status
      super("HTTP #{status} from SendGrid")
    end
  end

  class << self
    attr_accessor :failing_with

    def mails
      @mails ||= []
    end

    def send_mail(to:, subject:, body:)
      raise ApiError, failing_with if failing_with

      Mail.new(to, subject, body, SecureRandom.uuid).tap { |m| mails << m }
    end

    def reset!
      @mails = []
      self.failing_with = nil
    end
  end
end

Before do
  FakeSendgrid.reset!
  Sendgrid::ReceiptDelivery.client = FakeSendgrid
end

After do
  Sendgrid::ReceiptDelivery.client = nil
end
