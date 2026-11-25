require "rails_helper"

RSpec.describe Sendgrid::EventSigner do
  let(:signer) { described_class.generate }
  let(:payload) { [ { "sg_message_id" => "msg-abc-123", "event" => "delivered" } ].to_json }

  it "signs the way SendGrid does: base64 ECDSA P-256 over the timestamp followed by the body" do
    signature = signer.sign(payload, 1_700_000_000)

    public_key = OpenSSL::PKey.read(Base64.decode64(signer.public_key))
    expect(public_key.group.curve_name).to eq("prime256v1")
    expect(public_key.verify(OpenSSL::Digest.new("SHA256"), Base64.decode64(signature), "1700000000#{payload}"))
      .to be(true)
  end

  it "publishes the public key as base64 DER, the form SendGrid shows in its settings" do
    expect { OpenSSL::PKey.read(Base64.strict_decode64(signer.public_key)) }.not_to raise_error
  end

  it "can be rebuilt from its private key, so a demo key survives between runs" do
    copy = described_class.new(signer.private_key_pem)

    expect(copy.public_key).to eq(signer.public_key)
  end
end
