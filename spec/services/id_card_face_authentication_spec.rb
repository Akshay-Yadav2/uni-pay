require "rails_helper"

RSpec.describe IdCardFaceAuthentication do
  let(:session) { {} }
  let(:now) { Time.zone.parse("2026-11-06 12:00:00") }
  let(:challenge) { { id: "challenge-1", expires_at: now + 5.minutes, used: false } }
  let(:card_provider) { instance_double("IdCardProvider") }
  let(:authenticator) { instance_double("PlatformAuthenticator") }
  let(:audit_logger) { instance_double("AuthenticationAuditLogger", record: true) }
  let(:service) do
    described_class.new(card_provider: card_provider, authenticator: authenticator,
                        audit_logger: audit_logger, clock: -> { now })
  end

  def authenticate(card: { status: :verified, user_id: 42, provider_reference: "provider-user-42" },
                   platform_authentication: true)
    allow(card_provider).to receive(:verify).and_return(card)
    allow(authenticator).to receive(:verify).and_return(platform_authentication)

    service.call(card_reference: "card-token", card_assertion: "signed-card-assertion",
                 webauthn_assertion: "signed-webauthn-assertion", challenge: challenge,
                 session: session)
  end

  it "creates a session only after both signed assertions are verified" do
    result = authenticate

    expect(result).to be_success
    expect(session[:user_id]).to eq(42)
    expect(challenge[:used]).to be(true)
  end

  it "does not prompt the platform authenticator for a rejected card" do
    result = authenticate(card: { status: :revoked, provider_reference: "provider-user-42" })

    expect(result).not_to be_success
    expect(session).to be_empty
    expect(authenticator).not_to have_received(:verify)
  end

  it "leaves the session empty when platform authentication is cancelled" do
    result = authenticate(platform_authentication: false)

    expect(result).not_to be_success
    expect(session).to be_empty
    expect(challenge[:used]).to be(false)
  end

  it "rejects expired or replayed challenges" do
    challenge[:expires_at] = now - 1.second
    expect(authenticate).not_to be_success

    challenge[:expires_at] = now + 5.minutes
    challenge[:used] = true
    expect(authenticate).not_to be_success
    expect(session).to be_empty
  end

  it "records safe audit fields without raw assertions" do
    authenticate

    expect(audit_logger).to have_received(:record).with(
      event: "auth.id_card_platform_authenticator",
      outcome: "success",
      user_id: 42,
      provider_reference: "provider-user-42",
      reason: nil
    )
    expect(audit_logger).not_to have_received(:record).with(hash_including(card_assertion: anything))
  end
end
