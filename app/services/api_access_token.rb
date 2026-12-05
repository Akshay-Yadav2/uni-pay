class ApiAccessToken
  InvalidToken = Class.new(StandardError)

  ISSUER = "nyu-pay"
  AUDIENCE = "nyu-pay-api"
  ALGORITHM = "HS256"
  LIFETIME = 1.hour

  def self.issue(user:)
    now = Time.current
    claims = {
      sub: user.id.to_s,
      iat: now.to_i,
      exp: (now + LIFETIME).to_i,
      iss: ISSUER,
      aud: AUDIENCE,
      jti: SecureRandom.uuid,
      ver: user.api_token_version
    }

    JWT.encode(claims, signing_key, ALGORITHM)
  end

  def self.user(token)
    claims, = JWT.decode(
      token, signing_key, true,
      algorithm: ALGORITHM,
      required_claims: %w[sub iat exp iss aud jti ver],
      verify_iat: true,
      verify_iss: true, iss: ISSUER,
      verify_aud: true, aud: AUDIENCE
    )

    id = Integer(claims.fetch("sub"), 10)
    raise InvalidToken if id <= 0

    user = User.active.find_by(id: id)
    raise InvalidToken unless user && claims.fetch("ver") == user.api_token_version

    user
  rescue JWT::DecodeError, ArgumentError, TypeError, KeyError
    raise InvalidToken, "Invalid access token"
  end

  def self.signing_key
    Rails.application.key_generator.generate_key("nyu-pay-api-jwt-v1", 32)
  end
  private_class_method :signing_key
end
