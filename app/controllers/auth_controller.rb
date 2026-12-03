class AuthController < ApplicationController
  def create
    user = User.find_by(email: params[:email])

    #  &. = It prevents an error if no user is found.
    if user&.authenticate(params[:password])
      # unless means if the condition is false.
      if user.is_active? == false
        return render json: {
            error: "Your account has been deactivated"
          }, status: :unauthorized
      end

      token = JsonWebToken.encode({ user_id: user.id })

      render json: {
        message: "Login successful",
        token: token,
        user: user.as_json(
          only: [ :id, :name, :username, :email, :role ]
        )
      }, status: :ok

    else
      render json: {
        error: "Invalid credentials"
      }, status: :unauthorized
    end
  end

  def destroy
    token = request.headers["Authorization"]&.split(" ")&.last

    if token.present? == false
      return render json: { error: "Authentication token missing" }, status: :unauthorized
    end

    decoded = JsonWebToken.decode(token)

    if decoded.nil?
      return render json: { error: "Invalid or expired token" }, status: :unauthorized
    end

    # If the jti doesn't exist, Rails creates a record and saves its expiry.
    # If the jti already exists, Rails finds the existing record instead of creating a duplicate.

    JwtDenylist.create_or_find_by!(
      jti: decoded[:jti]
    ) do |denylist|
      denylist.exp = Time.at(decoded[:exp])
    end

    render json: {
      message: "Logout successful"
    }, status: :ok
  end
end

# time.at = Converts Unix timestamp into Ruby Time

# This controller will handle login and logout for all three roles.
# User sends email and password. We find the user using their email. We verify the password using authenticate. We check whether is_active is true.
# If both checks pass, we generate a JWT. We return the token to the user.

# render → Sends the response.
# return → Stops the method from executing further.
