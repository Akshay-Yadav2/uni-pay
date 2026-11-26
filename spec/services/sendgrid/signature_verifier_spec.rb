require "rails_helper"

RSpec.describe Sendgrid::SignatureVerifier do
  let(:signer) { Sendgrid::EventSigner.generate }
  let(:payload) { [ { "sg_message_id" => "msg-abc-123", "event" => "delivered" } ].to_json }
  let(:timestamp) { Time.current.to_i.to_s }

  def signature_for(body, at, with: signer)
    with.sign(body, at)
  end

  before { described_class.public_key = signer.public_key }
  after { described_class.public_key = nil }

  it "accepts a correctly signed, fresh post" do
    verifier = described_class.new(payload: payload, signature: signature_for(payload, timestamp), timestamp: timestamp)

    expect(verifier).to be_valid
  end

  it "rejects a post with no signature at all" do
    verifier = described_class.new(payload: payload, signature: nil, timestamp: timestamp)

    expect(verifier).not_to be_valid
  end

  it "rejects a signature that is not even valid base64 DER" do
    verifier = described_class.new(payload: payload, signature: "not-a-real-signature", timestamp: timestamp)

    expect(verifier).not_to be_valid
  end

  it "rejects a signature computed over a different body" do
    other = [ { "sg_message_id" => "msg-tampered", "event" => "delivered" } ].to_json
    verifier = described_class.new(payload: payload, signature: signature_for(other, timestamp), timestamp: timestamp)

    expect(verifier).not_to be_valid
  end

  it "rejects a post signed with somebody else's key" do
    impostor = Sendgrid::EventSigner.generate
    verifier = described_class.new(payload: payload, signature: signature_for(payload, timestamp, with: impostor),
                                   timestamp: timestamp)

    expect(verifier).not_to be_valid
  end

  it "rejects a replayed post whose timestamp is outside the tolerance" do
    old = 11.minutes.ago.to_i.to_s
    verifier = described_class.new(payload: payload, signature: signature_for(payload, old), timestamp: old)

    expect(verifier).not_to be_valid
  end

  it "still accepts a post from just inside the tolerance" do
    recent = 9.minutes.ago.to_i.to_s
    verifier = described_class.new(payload: payload, signature: signature_for(payload, recent), timestamp: recent)

    expect(verifier).to be_valid
  end

  it "refuses everything when no public key is configured" do
    described_class.public_key = nil
    verifier = described_class.new(payload: payload, signature: signature_for(payload, timestamp), timestamp: timestamp)

    expect(verifier).not_to be_valid
  end

  it "refuses everything when the configured key is not a public key" do
    described_class.public_key = "bm90LWEta2V5"
    verifier = described_class.new(payload: payload, signature: signature_for(payload, timestamp), timestamp: timestamp)

    expect(verifier).not_to be_valid
  end
end
