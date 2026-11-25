require "rails_helper"

RSpec.describe SmtpMailClient do
  # Mail's :test delivery method collects messages instead of opening an SMTP connection.
  let(:client) do
    described_class.new(from_address: "nyupay.demo@gmail.com", from_name: "NYU Pay", delivery_method: :test)
  end

  before { Mail::TestMailer.deliveries.clear }

  def send_receipt
    client.send_mail(to: "student@nyu.edu", subject: "Your receipt", body: "<p>Thanks for paying</p>")
  end

  def delivered
    Mail::TestMailer.deliveries.last
  end

  it "sends from the Gmail account under the app's name" do
    send_receipt

    expect(delivered[:from].formatted).to eq([ "NYU Pay <nyupay.demo@gmail.com>" ])
  end

  it "addresses the student with the receipt's subject" do
    send_receipt

    expect(delivered.to).to eq([ "student@nyu.edu" ])
    expect(delivered.subject).to eq("Your receipt")
  end

  it "sends the receipt as HTML" do
    send_receipt

    expect(delivered.mime_type).to eq("text/html")
    expect(delivered.body.decoded).to include("<p>Thanks for paying</p>")
  end

  it "returns the Message-ID, like the other email clients return theirs" do
    expect(send_receipt.message_id).to be_present.and eq(delivered.message_id)
  end

  it "uses Gmail's SMTP server with the app password" do
    gmail = described_class.gmail(address: "nyupay.demo@gmail.com", app_password: "abcd efgh ijkl mnop",
                                  from_name: "NYU Pay")

    expect(gmail.smtp_settings).to include(
      address: "smtp.gmail.com", port: 587, user_name: "nyupay.demo@gmail.com",
      password: "abcdefghijklmnop", enable_starttls_auto: true
    )
  end

  context "when the SMTP server refuses" do
    let(:refusing_server) do
      Class.new do
        def initialize(_settings); end

        def deliver!(_mail)
          raise Net::SMTPAuthenticationError.new("535-5.7.8 Username and Password not accepted")
        end
      end
    end
    let(:client) do
      described_class.new(from_address: "nyupay.demo@gmail.com", from_name: "NYU Pay",
                          delivery_method: refusing_server)
    end

    it "raises a DeliveryError carrying the server's reply" do
      expect { send_receipt }.to raise_error(SmtpMailClient::DeliveryError, /Username and Password not accepted/)
    end
  end
end
