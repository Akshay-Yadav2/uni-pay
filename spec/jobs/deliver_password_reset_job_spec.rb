require "rails_helper"

RSpec.describe DeliverPasswordResetJob do
  let(:user) { User.create!(name: "Student", email: "student@nyu.edu", password: "OldPassword123!") }
  let(:sent) { [] }

  before do
    messages = sent
    client = Object.new
    client.define_singleton_method(:send_mail) do |to:, subject:, body:|
      messages << { to: to, subject: subject, body: body }
    end
    Sendgrid::ReceiptDelivery.client = client
  end

  after { Sendgrid::ReceiptDelivery.client = nil }

  it "sends a working reset link through the configured email client" do
    described_class.perform_now(user.id)

    expect(sent.first).to include(to: user.email, subject: "Reset your NYU Pay password")
    link = Nokogiri::HTML(sent.first[:body]).at_css("a")["href"]
    token = Rack::Utils.parse_query(URI(link).query)["token"]
    expect(PasswordReset.user_for(token)).to eq(user)
  end
end
