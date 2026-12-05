module PasswordReset
  TOKEN_TTL = 30.minutes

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
