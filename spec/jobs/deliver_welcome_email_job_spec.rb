require "rails_helper"

RSpec.describe DeliverWelcomeEmailJob do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:user) { User.create!(name: "Riyansh Sachdev", email: "student@nyu.edu", password: "password123", tenant: tenant) }
  let(:client) do
    Class.new do
      attr_reader :sent
      attr_accessor :failing

      def initialize = (@sent = [])

      def send_mail(to:, subject:, body:)
        raise StandardError, "SMTP: 535 Username and Password not accepted" if failing

        @sent << { to: to, subject: subject, body: body }
        Struct.new(:message_id).new("msg-1")
      end
    end.new
  end

  before { Sendgrid::ReceiptDelivery.client = client }
  after { Sendgrid::ReceiptDelivery.client = nil }

  it "thanks the student for creating an account" do
    described_class.perform_now(user.id)

    mail = client.sent.last
    expect(mail).to include(to: "student@nyu.edu", subject: "Welcome to Uni Pay")
    text = Nokogiri::HTML(mail[:body]).text
    expect(text).to include("Hi Riyansh Sachdev", "Thanks for creating your Uni Pay account")
    expect(Nokogiri::HTML(mail[:body]).at_css("a")["href"]).to end_with("/login")
  end

  it "sends it to a student whose email is already confirmed, like a Google sign-up" do
    user.update!(email_confirmed_at: Time.current)

    described_class.perform_now(user.id)

    expect(client.sent.size).to eq(1)
  end

  it "logs the email as sent" do
    described_class.perform_now(user.id)

    expect(AuditLog.find_by!(event: "email.sent").audited_changes)
      .to eq("kind" => "welcome", "provider_message_id" => "msg-1")
  end

  it "logs a failed send without raising, so signup is never affected" do
    client.failing = true

    expect { described_class.perform_now(user.id) }.not_to raise_error
    expect(AuditLog.find_by!(event: "email.failed").audited_changes)
      .to eq("error" => "SMTP: 535 Username and Password not accepted")
  end

  it "does nothing for an account that no longer exists" do
    expect { described_class.perform_now(0) }.not_to raise_error
    expect(client.sent).to be_empty
  end
end
