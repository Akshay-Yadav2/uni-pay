# Confirms that a student owns their email address, so receipts are only sent
# to an inbox they can read. The link carries a signed token of the user id and
# the address it was issued for: it expires after a day and stops working if
# the student changes their address. No token is stored.
module EmailConfirmation
  TOKEN_TTL = 24.hours
  REQUEST_WAIT = 1.minute

  def self.token_for(user)
    verifier.generate([ user.id, user.email ], expires_in: TOKEN_TTL)
  end

  # Returns [outcome, user]; outcome is :confirmed, :already_confirmed or :invalid.
  def self.confirm!(token)
    user_id, email = verifier.verified(token.to_s)
    user = User.find_by(id: user_id) if user_id
    return [ :invalid, nil ] unless user && user.email == email
    return [ :already_confirmed, user ] if user.email_confirmed?

    user.update!(email_confirmed_at: Time.current)
    AuditLog.record!("email.confirmed", user: user, record: user)
    [ :confirmed, user ]
  end

  def self.record_request(user)
    AuditLog.record!("email.confirmation_requested", user: user, record: user)
  end

  def self.too_soon_for?(user)
    AuditLog.where(user: user, event: "email.confirmation_requested").where(created_at: REQUEST_WAIT.ago..).exists?
  end

  def self.verifier
    Rails.application.message_verifier("email_confirmation")
  end
end
