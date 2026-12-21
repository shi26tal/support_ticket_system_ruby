class JsonWebToken
  SECRET_KEY = Rails.application.credentials.dig(:jwt, :secret_key) # secret aauxa

   ACCESS_TOKEN_LIFETIME = 15.minutes

  # self.encode means we can call it directly using JsonWebToken.encode
  def self.encode(payload, exp = ACCESS_TOKEN_LIFETIME.from_now)
    payload = payload.dup # duplicate the payload to avoid modifying the original hash

    payload[:exp] = exp.to_i
    payload[:jti] = SecureRandom.uuid # jti is a unique identifier for the token. It helps us identify and revoke tokens if needed.

    # generate token
    JWT.encode(payload, SECRET_KEY)
  end

  def self.decode(token)
    body = JWT.decode(token, SECRET_KEY)[0]
    HashWithIndifferentAccess.new(body)
  # rescue JWT::DecodeError handles invalid, expired, or incorrectly signed tokens by returning nil
  rescue JWT::DecodeError
    nil
  end
end

# to generate - token = JsonWebToken.encode({ user_id: 4 })
# decode gareko token lai = JWT.decode(token, Rails.application.credentials.dig(:jwt, :secret_key))
#  [{"user_id" => 4, "exp" => 1796198361}, {"alg" => "HS256"}]


# when a user logs in, our server generates a JWT and sends it to the client.
# But what happens when the user tries to create a ticket later?
# Our server needs to know who is making that request.
# That's why we decode and verify the token.
