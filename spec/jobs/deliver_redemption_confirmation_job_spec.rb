require "rails_helper"

# After a student redeems a marketplace reward, they get an email confirming it,
# with a QR code that opens their reward pass.
RSpec.describe DeliverRedemptionConfirmationJob do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:student) { User.create!(name: "Ana Lopez", email: "al1234@nyu.edu", password: "password123", tenant: tenant) }
  let(:item) { MarketplaceItem.create!(tenant: tenant, name: "NYU Hoodie", credit_cost: 60, required_tier: "free") }
  let(:redemption) { MarketplaceRedemption.create!(user: student, marketplace_item: item, credits_spent: 60) }
  let(:sent) { [] }

  before do
    messages = sent
    client = Object.new
    client.define_singleton_method(:send_mail) do |to:, subject:, body:|
      messages << { to: to, subject: subject, body: body }
      Struct.new(:message_id).new("msg-123")
    end
    Sendgrid::ReceiptDelivery.client = client
  end

  after { Sendgrid::ReceiptDelivery.client = nil }

  def email_html
    Nokogiri::HTML(sent.sole[:body])
  end

  it "emails the student at their registered address" do
    described_class.perform_now(redemption.id)

    expect(sent.sole).to include(to: "al1234@nyu.edu", subject: "You redeemed NYU Hoodie on Uni Pay")
  end

  it "says what was redeemed and for how many credits" do
    described_class.perform_now(redemption.id)

    text = email_html.text.squish
    expect(text).to include("Hi Ana Lopez", "NYU Hoodie", "60 credits")
  end

  it "shows a QR code image that encodes the student's reward pass" do
    described_class.perform_now(redemption.id)

    qr = email_html.at_css("img[alt='QR code for your reward']")
    expect(qr["src"]).to eq(Rails.application.routes.url_helpers.reward_pass_qr_url(
      token: redemption.pass_token, host: "example.com"
    ))
  end

  it "links to the reward pass for mail apps that hide images" do
    described_class.perform_now(redemption.id)

    link = email_html.css("a").find { |a| a.text.include?("Open your reward pass") }
    token = URI(link["href"]).path.split("/").last
    expect(MarketplaceRedemption.find_by_pass_token(token)).to eq(redemption)
  end

  it "audit-logs the sent email" do
    described_class.perform_now(redemption.id)

    log = AuditLog.find_by!(event: "email.sent", user: student)
    expect(log.audited_changes).to include("kind" => "redemption_confirmation", "provider_message_id" => "msg-123")
  end

  it "logs a failed send instead of raising, so the redemption still stands" do
    client = Object.new
    client.define_singleton_method(:send_mail) { |**| raise "SendGrid is down" }
    Sendgrid::ReceiptDelivery.client = client

    expect { described_class.perform_now(redemption.id) }.not_to raise_error
    expect(AuditLog.find_by!(event: "email.failed", user: student).audited_changes).to eq("error" => "SendGrid is down")
    expect(redemption.reload).to be_persisted
  end

  it "does nothing for a redemption that no longer exists" do
    expect { described_class.perform_now(0) }.not_to raise_error
    expect(sent).to be_empty
  end
end
