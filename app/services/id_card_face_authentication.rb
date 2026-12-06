class IdCardFaceAuthentication
  Result = Struct.new(:success?, :message, keyword_init: true)

  def initialize(card_provider:, authenticator:, audit_logger:, clock: -> { Time.current })
    @card_provider = card_provider
    @authenticator = authenticator
    @audit_logger = audit_logger
    @clock = clock
  end

  def call(card_reference:, card_assertion:, webauthn_assertion:, challenge:, session:)
    card = @card_provider.verify(reference: card_reference, assertion: card_assertion)

    unless card[:status] == :verified
      record_audit(outcome: "failure", provider_reference: card[:provider_reference], reason: "card_rejected")
      return failure
    end

    if challenge[:used] || challenge[:expires_at] <= @clock.call
      record_audit(outcome: "failure", user_id: card[:user_id], reason: "challenge_rejected")
      return failure
    end

    verified = @authenticator.verify(
      challenge: challenge[:id],
      assertion: webauthn_assertion,
      user_id: card[:user_id]
    )

    unless verified
      record_audit(outcome: "failure", user_id: card[:user_id], reason: "platform_authenticator_rejected")
      return failure
    end

    challenge[:used] = true
    session[:user_id] = card[:user_id]
    User.find_by(id: card[:user_id])&.claim_welcome_credits!
    record_audit(outcome: "success", user_id: card[:user_id], provider_reference: card[:provider_reference])
    Result.new(success?: true, message: "Signed in successfully.")
  end

  private

  def failure
    Result.new(success?: false, message: "Unable to verify ID card and device authenticator.")
  end

  def record_audit(outcome:, user_id: nil, provider_reference: nil, reason: nil)
    @audit_logger.record(
      event: "auth.id_card_platform_authenticator",
      outcome: outcome,
      user_id: user_id,
      provider_reference: provider_reference,
      reason: reason
    )
  end
end
