module PasswordReset
  TOKEN_TTL = 30.minutes
  REQUEST_WAIT = 1.minute

  def self.too_soon_for?(user)
    AuditLog.where(user: user, event: "password.reset_requested").where(created_at: REQUEST_WAIT.ago..).exists?
  end

  def self.record_request(user)
    AuditLog.record!("password.reset_requested", user: user, record: user)
  end

  def self.token_for(user)
    verifier.generate([ user.id, user.password_digest ], expires_in: TOKEN_TTL)
  end

  def self.user_for(token)
    id, digest = verifier.verified(token.to_s)
    user = User.find_by(id: id) if id
    user if user && ActiveSupport::SecurityUtils.secure_compare(user.password_digest, digest.to_s)
  end

  def self.verifier
    Rails.application.message_verifier("password_reset")
  end
end
